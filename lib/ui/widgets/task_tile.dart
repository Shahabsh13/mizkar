import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../data/models/task.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    this.onTap,
    this.showDate = true,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final overdue = task.isOverdue;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Checkbox(
              value: task.done,
              onChanged: (_) => onToggle(),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14,
                      decoration: task.done
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: task.done
                          ? const Color(0xFF9A9A9A)
                          : const Color(0xFF1B1D24),
                    ),
                  ),
                  if (showDate && task.dueAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.alarm,
                            size: 12,
                            color: overdue ? scheme.error : const Color(0xFF8A8F9C),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DualDate.dueLabel(task.dueAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: overdue
                                  ? scheme.error
                                  : const Color(0xFF8A8F9C),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
