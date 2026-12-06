import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../core/services.dart';
import '../../data/models/task.dart';
import 'task_tile.dart';

/// تقویم شمسی با کارهای هر روز.
///
/// مناسبت‌ها و تعطیلات رسمی نیاز به یک منبع دادهٔ محلی دارند (جدول
/// occasions) که در این نسخه وجود ندارد؛ ساختار صفحه برای افزودن آن آماده
/// است: کافی است زیر هر روز یک نقطه/رنگ اضافه شود.
class CalendarSheet extends StatefulWidget {
  const CalendarSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CalendarSheet(),
    );
  }

  @override
  State<CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<CalendarSheet> {
  late int _year;
  late int _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    final jalali = DualDate.jalali(today);
    _year = jalali.year;
    _month = jalali.month;
    _selected = DateTime(today.year, today.month, today.day);
  }

  void _shift(int delta) {
    setState(() {
      _month += delta;
      if (_month > 12) {
        _month = 1;
        _year += 1;
      } else if (_month < 1) {
        _month = 12;
        _year -= 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final monthLength = DualDate.jalaliMonthLength(_year, _month);
    final first = DualDate.firstDayOfJalaliMonth(_year, _month);
    final leading = DualDate.weekdayColumn(first);
    final today = DateTime.now();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFBFAF7),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCD8CE),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '${DualDate.jalaliMonths[_month - 1]} ${DualDate.persianDigits('$_year')}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: DualDate.persianWeekdayShort
                    .map(
                      (label) => Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 4),
              _buildGrid(monthLength, leading, today),
              const Divider(height: 28),
              Padding(
                padding: const EdgeInsets.only(right: 4, bottom: 6),
                child: Text(
                  'کارهای ${DualDate.jalaliShort(_selected)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _DayTasks(day: _selected),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGrid(int monthLength, int leading, DateTime today) {
    final cells = <Widget>[];

    for (var i = 0; i < leading; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (var day = 1; day <= monthLength; day++) {
      final date = DualDate.jalaliToDate(_year, _month, day);
      final isToday = DualDate.sameDay(date, today);
      final isSelected = DualDate.sameDay(date, _selected);

      cells.add(
        GestureDetector(
          onTap: () => setState(() => _selected = date),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isSelected
                  ? Theme.of(context).colorScheme.primaryContainer
                  : isToday
                  ? const Color(0xFFEDEBE5)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            height: 38,
            alignment: Alignment.center,
            child: Text(
              DualDate.persianDigits('$day'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ),
      );
    }

    // چیدن در شبکهٔ هفت‌ستونه با Wrap به‌جای GridView (ارتفاع خودکار).
    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      final end = (i + 7 > cells.length) ? cells.length : i + 7;
      final slice = cells.sublist(i, end);
      rows.add(
        Row(
          children: [
            ...slice.map((cell) => Expanded(child: cell)).toList(),
            for (var pad = slice.length; pad < 7; pad++)
              const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );
    }
    return Column(children: rows);
  }
}

class _DayTasks extends StatelessWidget {
  const _DayTasks({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Task>>(
      future: Services.tasks.onDay(day),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final tasks = snapshot.data!;
        if (tasks.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Text(
              'کاری برای این روز ثبت نشده است.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        }
        return Column(
          children: [
            for (final task in tasks)
              TaskTile(
                task: task,
                onToggle: () => Services.tasks.toggle(task.id),
              ),
          ],
        );
      },
    );
  }
}
