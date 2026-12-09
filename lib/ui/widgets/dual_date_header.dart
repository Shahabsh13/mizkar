import 'package:flutter/material.dart';

import '../../core/dates.dart';

/// هدر تاریخ دوگانه؛ لمس آن تقویم را باز می‌کند.
class DualDateHeader extends StatelessWidget {
  const DualDateHeader({super.key, required this.onTap, this.date});

  final VoidCallback onTap;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final value = date ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('آرشیو من', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Text(
                  DualDate.jalaliLong(value),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(width: 4),
                const Icon(Icons.expand_more, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          DualDate.gregorianShort(value),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
