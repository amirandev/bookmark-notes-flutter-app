import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/reminder.dart';

const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _repeatLabels = {
  'none': 'None',
  'daily': 'Daily',
  'weekly': 'Weekly',
};

class AddReminderSheet extends StatefulWidget {
  final Reminder? existing;
  final bool isActive;
  final Function(Reminder) onSaved;

  const AddReminderSheet({
    super.key,
    this.existing,
    this.isActive = true,
    required this.onSaved,
  });

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _uuid = const Uuid();
  late DateTime _scheduledAt;
  late bool _isActive;
  late String _repeatType;
  late Set<int> _repeatDays;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController.text = e?.title ?? '';
    _notesController.text = e?.notes ?? '';
    _scheduledAt = e?.scheduledAt ?? DateTime.now().add(const Duration(hours: 1));
    _isActive = e?.isActive ?? widget.isActive;
    _repeatType = e?.repeatType ?? 'none';
    final days = e?.repeatDays;
    _repeatDays = days != null && days.isNotEmpty
        ? days.split(',').map((e) => int.tryParse(e.trim()) ?? 0).where((d) => d >= 1 && d <= 7).toSet()
        : <int>{};
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );
    if (time == null || !mounted) return;

    setState(() {
      _scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final daysStr = _repeatType == 'weekly' && _repeatDays.isNotEmpty
        ? (_repeatDays.toList()..sort()).join(',')
        : null;

    final reminder = Reminder(
      id: widget.existing?.id ?? _uuid.v4(),
      title: title,
      notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
      scheduledAt: _scheduledAt,
      isCompleted: widget.existing?.isCompleted ?? false,
      isActive: _isActive,
      repeatType: _repeatType,
      repeatDays: daysStr,
    );

    widget.onSaved(reminder);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(isEdit ? 'Edit Reminder' : 'New Reminder', style: theme.textTheme.titleLarge),
                Switch(
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _titleController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Reminder title',
                prefixIcon: const Icon(Icons.notifications_outlined),
                suffixIcon: !_isActive
                    ? const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: Text('OFF', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600)),
                      )
                    : null,
              ),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                hintText: 'Notes (optional)',
                prefixIcon: Icon(Icons.notes),
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(
                '${_scheduledAt.month}/${_scheduledAt.day}/${_scheduledAt.year} at ${_scheduledAt.hour.toString().padLeft(2, '0')}:${_scheduledAt.minute.toString().padLeft(2, '0')}',
                style: theme.textTheme.bodyLarge,
              ),
              trailing: FilledButton.tonal(
                onPressed: _pickDateTime,
                child: const Text('Change'),
              ),
            ),
            const SizedBox(height: 8),
            Text('Repeat', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: _repeatLabels.entries.map((e) {
                final selected = _repeatType == e.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: selected,
                    onSelected: (_) => setState(() => _repeatType = e.key),
                  ),
                );
              }).toList(),
            ),
            if (_repeatType == 'weekly') ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: List.generate(7, (i) {
                  final day = i + 1;
                  final selected = _repeatDays.contains(day);
                  return FilterChip(
                    label: Text(_dayLabels[i]),
                    selected: selected,
                    onSelected: (v) {
                      setState(() {
                        if (v) { _repeatDays.add(day); }
                        else { _repeatDays.remove(day); }
                      });
                    },
                  );
                }),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _repeatType == 'weekly' && _repeatDays.isEmpty
                    ? null
                    : _save,
                icon: Icon(isEdit ? Icons.save : Icons.add_alarm),
                label: Text(isEdit ? 'Save Changes' : 'Set Reminder'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
