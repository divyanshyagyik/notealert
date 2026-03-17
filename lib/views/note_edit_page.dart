import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../models/note_entry.dart';
import '../controllers/note_controller.dart';

class NoteEditPage extends StatefulWidget {
  final NoteEntry? note;
  const NoteEditPage({Key? key, this.note}) : super(key: key);

  @override
  State<NoteEditPage> createState() => _NoteEditPageState();
}

class _NoteEditPageState extends State<NoteEditPage> {
  final NoteController _noteController = Get.find();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late NoteCategory _category;
  late NoteUrgency _urgency;
  DateTime? _reminderTime;
  late DateTime _date;

  static const _bgGradient = LinearGradient(
    colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );
    _category = widget.note?.category ?? NoteCategory.personal;
    _urgency = widget.note?.urgency ?? NoteUrgency.low;
    _reminderTime = widget.note?.reminderTime;
    _date = widget.note?.date ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0C29),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Text(
          widget.note == null ? '✍️ New Note' : '✏️ Edit Note',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _saveNote,
            icon: const Icon(Icons.check, color: Colors.white),
            label: const Text(
              'Save',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              _glassCard(
                child: TextField(
                  controller: _titleController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Note title...',
                    hintStyle: TextStyle(color: Colors.white38, fontSize: 18),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Content
              _glassCard(
                child: TextField(
                  controller: _contentController,
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                  decoration: const InputDecoration(
                    hintText: 'Write your note here...',
                    hintStyle: TextStyle(color: Colors.white24),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                  maxLines: 6,
                  keyboardType: TextInputType.multiline,
                ),
              ),
              const SizedBox(height: 24),

              // Category
              const _SectionLabel('📁 Category'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    NoteCategory.values
                        .map((cat) => _categoryChip(cat))
                        .toList(),
              ),
              const SizedBox(height: 24),

              // Urgency
              const _SectionLabel('🚦 Urgency'),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children:
                    NoteUrgency.values.map((u) => _urgencyChip(u)).toList(),
              ),
              const SizedBox(height: 24),

              // Reminder time
              const _SectionLabel('⏰ Reminder'),
              const SizedBox(height: 10),
              _reminderPicker(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.07),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _categoryChip(NoteCategory cat) {
    final isSelected = _category == cat;
    return GestureDetector(
      onTap: () => setState(() => _category = cat),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? const Color(0xFF7C3AED)
                  : Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF7C3AED) : Colors.white24,
          ),
        ),
        child: Text(
          '${cat.emoji} ${cat.label}',
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white60,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _urgencyChip(NoteUrgency u) {
    final isSelected = _urgency == u;
    final color =
        u == NoteUrgency.high
            ? const Color(0xFFEF4444)
            : u == NoteUrgency.medium
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981);

    return GestureDetector(
      onTap: () => setState(() => _urgency = u),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? color.withOpacity(0.25)
                  : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : Colors.white24),
        ),
        child: Text(
          '${u.emoji} ${u.label}',
          style: TextStyle(
            color: isSelected ? color : Colors.white54,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _reminderPicker() {
    return GestureDetector(
      onTap: _pickReminderDateTime,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withOpacity(0.07),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            const Icon(Icons.alarm, color: Color(0xFF7C3AED)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _reminderTime != null
                    ? DateFormat('EEE, MMM dd · hh:mm a').format(_reminderTime!)
                    : 'Set a reminder time',
                style: TextStyle(
                  color: _reminderTime != null ? Colors.white : Colors.white38,
                  fontSize: 14,
                ),
              ),
            ),
            if (_reminderTime != null)
              GestureDetector(
                onTap: () => setState(() => _reminderTime = null),
                child: const Icon(Icons.clear, color: Colors.white38, size: 18),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickReminderDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _reminderTime ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      builder:
          (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFF7C3AED),
                surface: Color(0xFF302B63),
                onSurface: Colors.white,
              ),
            ),
            child: child!,
          ),
    );
    if (pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderTime ?? now),
      builder:
          (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFF7C3AED),
                surface: Color(0xFF302B63),
                onSurface: Colors.white,
              ),
            ),
            child: child!,
          ),
    );
    if (pickedTime == null) return;

    setState(() {
      _reminderTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _saveNote() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      Get.snackbar(
        'Oops',
        'Title cannot be empty',
        backgroundColor: Colors.red.shade800,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final note = NoteEntry(
      id: widget.note?.id,
      title: title,
      content: _contentController.text.trim(),
      date: _date,
      category: _category,
      urgency: _urgency,
      reminderTime: _reminderTime,
      isCompleted: widget.note?.isCompleted ?? false,
      completedAt: widget.note?.completedAt,
      snoozedUntil: widget.note?.snoozedUntil,
    );

    await _noteController.addOrUpdateNote(note);

    Get.back();
    Get.snackbar(
      '✅ Saved',
      _reminderTime != null
          ? 'Reminder set for ${DateFormat('hh:mm a').format(_reminderTime!)}'
          : 'Note saved successfully',
      backgroundColor: const Color(0xFF7C3AED),
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white54,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}
