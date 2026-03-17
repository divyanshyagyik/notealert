import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/note_controller.dart';
import '../models/note_entry.dart';
import '../widgets/BannerAdWidget.dart';
import '../widgets/NoAdsScreen.dart';
import 'email_auth/sign_in_page.dart';
import 'note_edit_page.dart';
import 'stats_dashboard_page.dart';

class NotesHomePage extends StatefulWidget {
  @override
  State<NotesHomePage> createState() => _NotesHomePageState();
}

class _NotesHomePageState extends State<NotesHomePage> {
  final NoteController _noteController = Get.find();
  final AuthController _authController = Get.find();
  NoteCategory? _selectedCategory;
  bool _showCompleted = false;

  static const _bgGradient = LinearGradient(
    colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    if (_authController.firebaseUser.value == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Get.offAll(() => SignInPage()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F0C29),
      appBar: _buildAppBar(),
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: Column(
          children: [
            _buildCategoryFilter(),
            _buildCompletedToggle(),
            Expanded(child: _buildNotesList()),
            BannerAdWidget(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF7C3AED),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'New Note',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () => Get.to(() => NoteEditPage()),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: RichText(
        text: const TextSpan(
          children: [
            TextSpan(
              text: 'Note',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextSpan(
              text: 'Alert',
              style: TextStyle(
                color: Color(0xFF7C3AED),
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.bar_chart_rounded, color: Colors.white),
          tooltip: 'Stats',
          onPressed: () => Get.to(() => StatsDashboardPage()),
        ),
        IconButton(
          icon: const Icon(Icons.no_accounts_outlined, color: Colors.white),
          tooltip: 'Premium',
          onPressed: () => Get.to(() => PremiumPage()),
        ),
        PopupMenuButton<String>(
          icon: const CircleAvatar(
            backgroundColor: Color(0xFF7C3AED),
            child: Icon(Icons.person, color: Colors.white, size: 18),
          ),
          color: const Color(0xFF302B63),
          itemBuilder:
              (_) => [
                const PopupMenuItem(
                  value: 'logout',
                  child: Text('Logout', style: TextStyle(color: Colors.white)),
                ),
              ],
          onSelected: (v) async {
            if (v == 'logout') {
              await _authController.signOut();
              Get.offAllNamed('/sign-in');
            }
          },
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    final categories = [null, ...NoteCategory.values];
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (_, i) {
          final cat = categories[i];
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8, top: 8, bottom: 4),
            child: GestureDetector(
              onTap: () => setState(() => _selectedCategory = cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? const Color(0xFF7C3AED)
                          : Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color:
                        isSelected ? const Color(0xFF7C3AED) : Colors.white24,
                  ),
                ),
                child: Text(
                  cat == null ? '✨ All' : '${cat.emoji} ${cat.label}',
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompletedToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Text(
            _showCompleted ? 'Showing completed' : 'Showing active',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const Spacer(),
          Switch(
            value: _showCompleted,
            activeColor: const Color(0xFF7C3AED),
            onChanged: (v) => setState(() => _showCompleted = v),
          ),
          const Text(
            'Done',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesList() {
    return Obx(() {
      var filtered =
          _noteController.notes
              .where(
                (n) =>
                    n.isCompleted == _showCompleted &&
                    (_selectedCategory == null ||
                        n.category == _selectedCategory),
              )
              .toList();

      if (filtered.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📝', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                _showCompleted
                    ? 'No completed notes yet'
                    : 'No notes here.\nTap + to add one!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 15),
              ),
            ],
          ),
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: filtered.length,
        itemBuilder: (_, i) => _buildNoteCard(filtered[i]),
      );
    });
  }

  Widget _buildNoteCard(NoteEntry note) {
    final urgencyColor =
        note.urgency == NoteUrgency.high
            ? const Color(0xFFEF4444)
            : note.urgency == NoteUrgency.medium
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Slidable(
        key: ValueKey(note.id),
        startActionPane: ActionPane(
          motion: const DrawerMotion(),
          children: [
            SlidableAction(
              onPressed: (_) => _noteController.markDone(note),
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              icon: Icons.check_circle_outline,
              label: 'Done',
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(16),
              ),
            ),
          ],
        ),
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          children: [
            SlidableAction(
              onPressed: (_) => _showSnoozeDialog(note),
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: Colors.white,
              icon: Icons.snooze,
              label: 'Snooze',
            ),
            SlidableAction(
              onPressed: (_) {
                if (note.id != null) _noteController.deleteNote(note.id!);
              },
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              icon: Icons.delete_outline,
              label: 'Delete',
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(16),
              ),
            ),
          ],
        ),
        child: GestureDetector(
          onTap: () => Get.to(() => NoteEditPage(note: note)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.10),
                  Colors.white.withOpacity(0.04),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white12),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Urgency indicator bar
                Container(
                  width: 4,
                  height: 60,
                  decoration: BoxDecoration(
                    color: urgencyColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            note.category.emoji,
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              note.title,
                              style: TextStyle(
                                color:
                                    note.isCompleted
                                        ? Colors.white38
                                        : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                decoration:
                                    note.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (note.content.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          note.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: urgencyColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: urgencyColor.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              '${note.urgency.emoji} ${note.urgency.label}',
                              style: TextStyle(
                                color: urgencyColor,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (note.formattedReminderTime != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.alarm,
                                    size: 10,
                                    color: Colors.white54,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    note.formattedReminderTime!,
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.white24, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSnoozeDialog(NoteEntry note) {
    final options = [
      ('15 minutes', const Duration(minutes: 15)),
      ('1 hour', const Duration(hours: 1)),
      ('3 hours', const Duration(hours: 3)),
      ('Tomorrow', const Duration(hours: 24)),
    ];

    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xFF302B63),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '⏰ Snooze for...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...options.map(
                (opt) => ListTile(
                  title: Text(
                    opt.$1,
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Get.back();
                    _noteController.snoozeNote(note, opt.$2);
                    Get.snackbar(
                      '⏰ Snoozed',
                      'Reminder set for ${opt.$1} from now',
                      backgroundColor: const Color(0xFF7C3AED),
                      colorText: Colors.white,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
