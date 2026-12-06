/// نرمال‌سازی متن فارسی/عربی.
///
/// هر متنی که در ایندکس FTS5 نوشته یا برای جستجو استفاده می‌شود باید از این
/// مسیر بگذرد، وگرنه «كاري» و «کاری» پیدا نمی‌شوند. همین تابع ارقام فارسی و
/// عربی را هم به ASCII تبدیل می‌کند تا جستجوی «۱۴۰۴» و «1404» یکی باشد.
String normalizeFa(String input) {
  if (input.isEmpty) return '';
  final sb = StringBuffer();
  for (final rune in input.runes) {
    var c = rune;

    // ارقام فارسی و عربی
    if (c >= 0x06F0 && c <= 0x06F9) {
      c = 0x30 + (c - 0x06F0);
    } else if (c >= 0x0660 && c <= 0x0669) {
      c = 0x30 + (c - 0x0660);
    } else {
      switch (c) {
        case 0x064A: // ي
        case 0x0649: // ى
          c = 0x06CC; // ی
          break;
        case 0x0643: // ك
          c = 0x06A9; // ک
          break;
        case 0x0629: // ة
          c = 0x0647; // ه
          break;
        case 0x0622: // آ
        case 0x0623: // أ
        case 0x0625: // إ
          c = 0x0627; // ا
          break;
        case 0x0624: // ؤ
          c = 0x0648; // و
          break;
        case 0x0626: // ئ
          c = 0x06CC; // ی
          break;
        case 0x200C: // نیم‌فاصله
        case 0x200D:
        case 0x200E:
        case 0x200F:
          c = 0x20;
          break;
        default:
          break;
      }
    }

    // اعراب و تنویین
    if (c >= 0x064B && c <= 0x0652) continue;
    if (c == 0x0640) continue; // کشیده

    if (c >= 0x41 && c <= 0x5A) c += 32; // A-Z -> a-z
    sb.writeCharCode(c);
  }

  return sb
      .toString()
      .replaceAll(RegExp(r'[\u0000-\u001F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// ساخت عبارت MATCH برای FTS5.
///
/// هر توکن به‌صورت پیشوندی جستجو می‌شود تا «فاکت» هم «فاکتور» را پیدا کند.
String buildFtsQuery(String raw) {
  final normalized = normalizeFa(raw);
  if (normalized.isEmpty) return '';
  final tokens = normalized
      .split(' ')
      .map((t) => t.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ''))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return '';
  return tokens.map((t) => '"$t"*').join(' AND ');
}

/// متن چندخطی را برای ذخیره در ستون body آماده می‌کند.
String indexableText(String raw) => normalizeFa(raw.replaceAll('\n', ' '));
