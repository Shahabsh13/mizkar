import 'dart:io';

import 'package:image/image.dart' as img;

/// تصویر اصلی کاربر را به ۱۰۲۴×۱۰۲۴ تبدیل می‌کند.
void main() {
  final bytes = File('assets/icon/source.png').readAsBytesSync();
  final source = img.decodeImage(bytes)!;
  final resized = img.copyResize(source, width: 1024, height: 1024);
  File('assets/icon/app_icon.png').writeAsBytesSync(img.encodePng(resized));
  stdout.writeln('assets/icon/app_icon.png written from user image');
}
