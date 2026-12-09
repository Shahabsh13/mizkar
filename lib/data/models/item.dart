import '../../core/dates.dart';

enum ItemType { note, link, file }

ItemType itemTypeFromString(String value) => ItemType.values.firstWhere(
  (t) => t.name == value,
  orElse: () => ItemType.note,
);

/// یک رکورد واحد برای «هر چیز»: یادداشت، لینک یا فایل.
///
/// جستجو، سنجاق، دسترسی اخیر و سطل بازیافت فقط یک‌بار روی همین جدول
/// نوشته می‌شوند، نه برای هر نوع محتوا جداگانه.
class Item {
  const Item({
    required this.id,
    required this.type,
    required this.title,
    required this.preview,
    required this.createdAt,
    required this.updatedAt,
    this.projectId,
    this.isPinned = false,
    this.deletedAt,
  });

  final String id;
  final ItemType type;
  final String title;
  final String preview;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? projectId;
  final bool isPinned;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
  bool get isUntitled => title.trim().isEmpty;
  String get displayTitle => isUntitled ? 'بدون عنوان' : title;

  Item copyWith({
    String? id,
    ItemType? type,
    String? title,
    String? preview,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? projectId,
    bool clearProject = false,
    bool? isPinned,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Item(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      preview: preview ?? this.preview,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      projectId: clearProject ? null : (projectId ?? this.projectId),
      isPinned: isPinned ?? this.isPinned,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'type': type.name,
    'title': title,
    'preview': preview,
    'project_id': projectId,
    'is_pinned': isPinned ? 1 : 0,
    'created_at': DualDate.toMs(createdAt),
    'updated_at': DualDate.toMs(updatedAt),
    'deleted_at': deletedAt == null ? null : DualDate.toMs(deletedAt!),
  };

  factory Item.fromMap(Map<String, Object?> map) {
    return Item(
      id: map['id'] as String,
      type: itemTypeFromString((map['type'] as String?) ?? 'note'),
      title: (map['title'] as String?) ?? '',
      preview: (map['preview'] as String?) ?? '',
      projectId: map['project_id'] as String?,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      createdAt: DualDate.fromMs(map['created_at'] as int?) ?? DateTime.now(),
      updatedAt: DualDate.fromMs(map['updated_at'] as int?) ?? DateTime.now(),
      deletedAt: DualDate.fromMs(map['deleted_at'] as int?),
    );
  }
}
