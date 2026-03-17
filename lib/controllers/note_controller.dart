import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/note_entry.dart';
import '../controllers/auth_controller.dart';
import '../services/notification_service.dart';

class NoteStats {
  final int totalNotes;
  final int completedNotes;
  final int pendingNotes;
  final double completionRate; // 0.0 – 1.0
  final double avgResponseSpeedMinutes;
  final Map<NoteCategory, int> categoryBreakdown;
  final Map<NoteCategory, int> completedByCategory;
  final int currentStreak; // consecutive days with ≥1 completion
  final List<double> weeklyCompletionRates; // last 7 days

  const NoteStats({
    required this.totalNotes,
    required this.completedNotes,
    required this.pendingNotes,
    required this.completionRate,
    required this.avgResponseSpeedMinutes,
    required this.categoryBreakdown,
    required this.completedByCategory,
    required this.currentStreak,
    required this.weeklyCompletionRates,
  });
}

class NoteController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RxList<NoteEntry> notes = <NoteEntry>[].obs;
  final AuthController _authController = Get.find();
  final NotificationService _notificationService = NotificationService();

  StreamSubscription? _notesSubscription;

  @override
  void onInit() {
    super.onInit();
    ever(_authController.firebaseUser, (user) {
      if (user != null) {
        _loadNotes(user.uid);
      } else {
        _clearNotes();
      }
    });
    if (_authController.firebaseUser.value != null) {
      _loadNotes(_authController.firebaseUser.value!.uid);
    }
  }

  void _loadNotes(String userId) {
    _notesSubscription?.cancel();
    _notesSubscription = _firestore
        .collection('users')
        .doc(userId)
        .collection('notes')
        .orderBy('date', descending: true)
        .snapshots()
        .listen((snapshot) {
          notes.assignAll(
            snapshot.docs.map((doc) => NoteEntry.fromFirestore(doc)).toList(),
          );
        });
  }

  void _clearNotes() {
    notes.clear();
    _notesSubscription?.cancel();
    _notesSubscription = null;
  }

  Future<void> addOrUpdateNote(NoteEntry note) async {
    final userId = _authController.firebaseUser.value?.uid;
    if (userId == null) throw Exception('User not logged in');

    final collection = _firestore
        .collection('users')
        .doc(userId)
        .collection('notes');

    String noteId;
    if (note.id == null) {
      final ref = await collection.add(note.toFirestore());
      noteId = ref.id;
    } else {
      await collection.doc(note.id).update(note.toFirestore());
      noteId = note.id!;
    }

    // Cancel old notification and reschedule
    await _notificationService.cancelNotification(noteId);
    if (note.reminderTime != null) {
      final updatedNote = note.copyWith(id: noteId);
      await _notificationService.scheduleNoteReminder(updatedNote);
    }
  }

  Future<void> markDone(NoteEntry note) async {
    if (note.id == null) return;
    final userId = _authController.firebaseUser.value?.uid;
    if (userId == null) return;

    final updated = note.copyWith(
      isCompleted: true,
      completedAt: DateTime.now(),
    );

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(note.id)
        .update(updated.toFirestore());

    await _notificationService.cancelNotification(note.id!);

    // Check milestones
    final completedCount = notes.where((n) => n.isCompleted).length + 1;
    if (completedCount == 10 || completedCount == 50 || completedCount == 100) {
      await _notificationService.showImmediateNotification(
        '🎉 Milestone reached!',
        'You\'ve completed $completedCount notes! Keep it up!',
      );
    }
  }

  Future<void> snoozeNote(NoteEntry note, Duration duration) async {
    if (note.id == null) return;
    final userId = _authController.firebaseUser.value?.uid;
    if (userId == null) return;

    final newReminder = DateTime.now().add(duration);
    final updated = note.copyWith(
      snoozedUntil: newReminder,
      reminderTime: newReminder,
    );

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(note.id)
        .update(updated.toFirestore());

    await _notificationService.cancelNotification(note.id!);
    await _notificationService.scheduleNoteReminder(updated);
  }

  Future<void> deleteNote(String id) async {
    try {
      final userId = _authController.firebaseUser.value?.uid;
      if (userId == null) throw Exception('User not logged in');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notes')
          .doc(id)
          .delete();

      await _notificationService.cancelNotification(id);
      notes.removeWhere((n) => n.id == id);
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete note: ${e.toString()}');
      rethrow;
    }
  }

  NoteStats getStats() {
    final total = notes.length;
    final completed = notes.where((n) => n.isCompleted).toList();
    final pending = notes.where((n) => !n.isCompleted).toList();

    final completionRate = total > 0 ? completed.length / total : 0.0;

    final responseSpeeds =
        completed
            .map((n) => n.responseSpeedMinutes)
            .whereType<double>()
            .toList();
    final avgSpeed =
        responseSpeeds.isNotEmpty
            ? responseSpeeds.reduce((a, b) => a + b) / responseSpeeds.length
            : 0.0;

    // Category breakdown
    final categoryBreakdown = <NoteCategory, int>{};
    final completedByCategory = <NoteCategory, int>{};
    for (final cat in NoteCategory.values) {
      categoryBreakdown[cat] = notes.where((n) => n.category == cat).length;
      completedByCategory[cat] =
          completed.where((n) => n.category == cat).length;
    }

    // Weekly completion rates (last 7 days)
    final now = DateTime.now();
    final weeklyRates = List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      final dayNotes = notes.where(
        (n) =>
            n.date.year == day.year &&
            n.date.month == day.month &&
            n.date.day == day.day,
      );
      final dayCompleted = dayNotes.where((n) => n.isCompleted).length;
      final dayTotal = dayNotes.length;
      return dayTotal > 0 ? dayCompleted / dayTotal : 0.0;
    });

    // Streak: consecutive days with ≥1 completed note
    int streak = 0;
    for (int i = 0; i < 365; i++) {
      final day = DateTime(now.year, now.month, now.day - i);
      final hasCompletion = completed.any(
        (n) =>
            n.completedAt != null &&
            n.completedAt!.year == day.year &&
            n.completedAt!.month == day.month &&
            n.completedAt!.day == day.day,
      );
      if (hasCompletion) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }

    return NoteStats(
      totalNotes: total,
      completedNotes: completed.length,
      pendingNotes: pending.length,
      completionRate: completionRate,
      avgResponseSpeedMinutes: avgSpeed,
      categoryBreakdown: categoryBreakdown,
      completedByCategory: completedByCategory,
      currentStreak: streak,
      weeklyCompletionRates: weeklyRates,
    );
  }

  @override
  void onClose() {
    _notesSubscription?.cancel();
    super.onClose();
  }
}
