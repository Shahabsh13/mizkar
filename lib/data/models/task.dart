import '../../core/dates.dart';

/// تسک — تنها منبع حقیقت برای وضعیت کارها.
///
/// بلوک تسک درون یادداشت چیزی جز `taskId` نگه نمی‌دارد؛ هم داشبورد و هم
/// ویرایشگر همین رکورد را می‌خوانند و می‌نویسند. به همین دلیل تیک زدن در هر
/// دو جا هم‌زمان دیده می‌شود و هیچ وضعیتی دو نسخه‌ای نمی‌شود.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.itemId,
    this.blockId,
    this.done = false,
    this.dueAt,
    this.remindAt,
    this.priority = 0,
    this.completedAt,
    this.repeatRule = '',
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? itemId;
  final String? blockId;
  final bool done;
  final DateTime? dueAt;
  final DateTime? remindAt;
  final int priority;
  final DateTime? completedAt;

  /// `daily`، `weekly`، `monthly`، `yearly` یا رشتهٔ خالی.
  final String repeatRule;

  bool get repeats => repeatRule.isNotEmpty;

  bool get isOverdue =>
      !done && dueAt != null && dueAt!.isBefore(DateTime.now());

  bool get isDueToday => dueAt != null && DualDate.isToday(dueAt!);

  Task copyWith({
    String? title,
    String? itemId,
    String? blockId,
    bool? done,
    DateTime? dueAt,
    bool clearDue = false,
    DateTime? remindAt,
    bool clearRemind = false,
    int? priority,
    DateTime? completedAt,
    bool clearCompleted = false,
    String? repeatRule,
    DateTime? updatedAt,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      itemId: itemId ?? this.itemId,
      blockId: blockId ?? this.blockId,
      done: done ?? this.done,
      dueAt: clearDue ? null : (dueAt ?? this.dueAt),
      remindAt: clearRemind ? null : (remindAt ?? this.remindAt),
      priority: priority ?? this.priority,
      repeatRule: repeatRule ?? this.repeatRule,
      completedAt: clearCompleted
          ? null
          : (completedAt ?? this.completedAt),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'item_id': itemId,
    'block_id': blockId,
    'title': title,
    'done': done ? 1 : 0,
    'due_at': dueAt == null ? null : DualDate.toMs(dueAt!),
    'remind_at': remindAt == null ? null : DualDate.toMs(remindAt!),
    'priority': priority,
    'repeat_rule': repeatRule,
    'created_at': DualDate.toMs(createdAt),
    'updated_at': DualDate.toMs(updatedAt),
    'completed_at': completedAt == null ? null : DualDate.toMs(completedAt!),
  };

  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as String,
      itemId: map['item_id'] as String?,
      blockId: map['block_id'] as String?,
      title: (map['title'] as String?) ?? '',
      done: (map['done'] as int? ?? 0) == 1,
      dueAt: DualDate.fromMs(map['due_at'] as int?),
      remindAt: DualDate.fromMs(map['remind_at'] as int?),
      priority: (map['priority'] as int?) ?? 0,
      repeatRule: (map['repeat_rule'] as String?) ?? '',
      createdAt: DualDate.fromMs(map['created_at'] as int?) ?? DateTime.now(),
      updatedAt: DualDate.fromMs(map['updated_at'] as int?) ?? DateTime.now(),
      completedAt: DualDate.fromMs(map['completed_at'] as int?),
    );
  }
}
