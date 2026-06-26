import 'package:flutter/material.dart';
import '../models/reminder.dart';

class ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onToggle;

  const ReminderCard({
    super.key,
    required this.reminder,
    this.onTap,
    this.onDelete,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final past = reminder.scheduledAt.isBefore(DateTime.now()) && !reminder.isCompleted;

    return Opacity(
      opacity: reminder.isActive ? 1 : 0.55,
      child: Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: reminder.isActive ? onToggle : null,
                child: Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: reminder.isCompleted
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    border: Border.all(
                      color: reminder.isCompleted
                          ? theme.colorScheme.primary
                          : past
                              ? theme.colorScheme.error
                              : theme.colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  child: reminder.isCompleted
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: reminder.isCompleted ? TextDecoration.lineThrough : null,
                        color: reminder.isCompleted
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                      ),
                    ),
                    if (reminder.notes != null && reminder.notes!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        reminder.notes!,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          past ? Icons.error_outline : Icons.schedule,
                          size: 14,
                          color: past ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDateTime(reminder.scheduledAt),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: past ? theme.colorScheme.error : null,
                          ),
                        ),
                        if (reminder.repeatType != 'none') ...[
                          const SizedBox(width: 8),
                          Icon(Icons.repeat, size: 14, color: theme.colorScheme.onSurfaceVariant),
                          const SizedBox(width: 2),
                          Text(
                            _repeatLabel(reminder),
                            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
                          ),
                        ],
                        if (!reminder.isActive) ...[
                          const SizedBox(width: 8),
                          Text('OFF', style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.w600)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  icon: Icon(Icons.delete_outline, size: 20, color: theme.colorScheme.error),
                  onPressed: onDelete,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  String _repeatLabel(Reminder r) {
    if (r.repeatType == 'daily') return 'Daily';
    if (r.repeatType == 'weekly' && r.repeatDays != null) {
      final days = r.repeatDays!.split(',').map((e) {
        final idx = int.tryParse(e.trim());
        if (idx == null) return '';
        const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return labels[idx - 1];
      }).join(',');
      return days;
    }
    return '';
  }

  String _formatDateTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);

    final time = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    if (date == today) return 'Today at $time';
    if (date == today.add(const Duration(days: 1))) return 'Tomorrow at $time';
    return '${dt.month}/${dt.day}/${dt.year} at $time';
  }
}
