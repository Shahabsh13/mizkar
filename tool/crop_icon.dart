import 'dart:io';

import 'package:image/image.dart' as img;

/// تصویر تولیدشده را کمی کراپ و به ۱۰۲۴×۱۰۲۴ تبدیل می‌کند.
void main() {
  final bytes = File('/tmp/icon_v2.jpg').readAsBytesSync();
  final source = img.decodeImage(bytes)!;
  final cropped = img.copyCrop(source, x: 8, y: 8, width: 1008, height: 1008);
  final resized = img.copyResize(cropped, width: 1024, height: 1024);
  File('assets/icon/app_icon.png').writeAsBytesSync(img.encodePng(resized));
  stdout.writeln('assets/icon/app_icon.png written');
}
