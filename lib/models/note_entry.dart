import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

enum NoteCategory { work, personal, shopping, health, ideas, resources }

enum NoteUrgency { low, medium, high }

extension NoteCategoryExt on NoteCategory {
  String get label {
    switch (this) {
      case NoteCategory.work:
        return 'Work';
      case NoteCategory.personal:
        return 'Personal';
      case NoteCategory.shopping:
        return 'Shopping';
      case NoteCategory.health:
        return 'Health';
      case NoteCategory.ideas:
        return 'Ideas';
      case NoteCategory.resources:
        return 'Resources';
    }
  }

  String get emoji {
    switch (this) {
      case NoteCategory.work:
        return '💼';
      case NoteCategory.personal:
        return '🏠';
      case NoteCategory.shopping:
        return '🛒';
      case NoteCategory.health:
        return '💊';
      case NoteCategory.ideas:
        return '💡';
      case NoteCategory.resources:
        return '🔗';
    }
  }

  static NoteCategory fromString(String? s) {
    switch (s) {
      case 'work':
        return NoteCategory.work;
      case 'personal':
        return NoteCategory.personal;
      case 'shopping':
        return NoteCategory.shopping;
      case 'health':
        return NoteCategory.health;
      case 'ideas':
        return NoteCategory.ideas;
      case 'resources':
        return NoteCategory.resources;
      default:
        return NoteCategory.personal;
    }
  }
}

extension NoteUrgencyExt on NoteUrgency {
  String get label {
    switch (this) {
      case NoteUrgency.low:
        return 'Low';
      case NoteUrgency.medium:
        return 'Medium';
      case NoteUrgency.high:
        return 'High';
    }
  }

  String get emoji {
    switch (this) {
      case NoteUrgency.low:
        return '🟢';
      case NoteUrgency.medium:
        return '🟡';
      case NoteUrgency.high:
        return '🔴';
    }
  }

  static NoteUrgency fromString(String? s) {
    switch (s) {
      case 'medium':
        return NoteUrgency.medium;
      case 'high':
        return NoteUrgency.high;
      default:
        return NoteUrgency.low;
    }
  }
}

class NoteEntry {
  String? id;
  final String title;
  final String content;
  final DateTime date;
  final NoteCategory category;
  final NoteUrgency urgency;
  final DateTime? reminderTime;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime? snoozedUntil;

  NoteEntry({
    this.id,
    required this.title,
    required this.content,
    required this.date,
    this.category = NoteCategory.personal,
    this.urgency = NoteUrgency.low,
    this.reminderTime,
    this.isCompleted = false,
    this.completedAt,
    this.snoozedUntil,
  });

  NoteEntry copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? date,
    NoteCategory? category,
    NoteUrgency? urgency,
    DateTime? reminderTime,
    bool? isCompleted,
    DateTime? completedAt,
    DateTime? snoozedUntil,
  }) {
    return NoteEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      date: date ?? this.date,
      category: category ?? this.category,
      urgency: urgency ?? this.urgency,
      reminderTime: reminderTime ?? this.reminderTime,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
    );
  }

  factory NoteEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NoteEntry(
      id: doc.id,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      category: NoteCategoryExt.fromString(data['category']),
      urgency: NoteUrgencyExt.fromString(data['urgency']),
      reminderTime: (data['reminderTime'] as Timestamp?)?.toDate(),
      isCompleted: data['isCompleted'] ?? false,
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      snoozedUntil: (data['snoozedUntil'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'content': content,
      'date': Timestamp.fromDate(date),
      'category': category.name,
      'urgency': urgency.name,
      'reminderTime':
          reminderTime != null ? Timestamp.fromDate(reminderTime!) : null,
      'isCompleted': isCompleted,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'snoozedUntil':
          snoozedUntil != null ? Timestamp.fromDate(snoozedUntil!) : null,
    };
  }

  String get formattedDate => DateFormat('MMM dd, yyyy').format(date);

  String? get formattedReminderTime =>
      reminderTime != null
          ? DateFormat('MMM dd, hh:mm a').format(reminderTime!)
          : null;

  /// Response speed in minutes (null if not completed or no reminder)
  double? get responseSpeedMinutes {
    if (!isCompleted || completedAt == null || reminderTime == null)
      return null;
    return completedAt!.difference(reminderTime!).inSeconds / 60.0;
  }
}
