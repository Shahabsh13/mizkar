import 'dart:convert';

import '../../core/dates.dart';

enum BlockKind { text, task, file, voice, sheet, sketch, link }

BlockKind blockKindFromString(String value) => BlockKind.values.firstWhere(
  (k) => k.name == value,
  orElse: () => BlockKind.text,
);

/// یک بلوک در سند پویا.
///
/// محتوای ساختاریافته (ردیف‌های شیت، مسیر صدا، نقاط ترسیم، شناسهٔ فایل یا تسک)
/// در [data] به‌صورت JSON نگه داشته می‌شود و متن قابل‌جستجو در [text].
class Block {
  const Block({
    required this.id,
    required this.itemId,
    required this.kind,
    required this.position,
    this.text = '',
    this.data = const <String, dynamic>{},
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String itemId;
  final BlockKind kind;
  final int position;
  final String text;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final DateTime updatedAt;

  String? get taskId => data['taskId'] as String?;
  String? get fileId => data['fileId'] as String?;
  String? get audioPath => data['path'] as String?;

  Block copyWith({
    String? id,
    String? itemId,
    BlockKind? kind,
    int? position,
    String? text,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Block(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      kind: kind ?? this.kind,
      position: position ?? this.position,
      text: text ?? this.text,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'item_id': itemId,
    'kind': kind.name,
    'position': position,
    'text': text,
    'data': jsonEncode(data),
    'created_at': DualDate.toMs(createdAt),
    'updated_at': DualDate.toMs(updatedAt),
  };

  factory Block.fromMap(Map<String, Object?> map) {
    Map<String, dynamic> data = const <String, dynamic>{};
    final raw = map['data'] as String?;
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) data = decoded;
    }
    return Block(
      id: map['id'] as String,
      itemId: (map['item_id'] as String?) ?? '',
      kind: blockKindFromString((map['kind'] as String?) ?? 'text'),
      position: (map['position'] as int?) ?? 0,
      text: (map['text'] as String?) ?? '',
      data: data,
      createdAt: DualDate.fromMs(map['created_at'] as int?) ?? DateTime.now(),
      updatedAt: DualDate.fromMs(map['updated_at'] as int?) ?? DateTime.now(),
    );
  }
}
