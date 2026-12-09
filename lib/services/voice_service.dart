import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../core/utils.dart';

/// ضبط یادداشت صوتی با فرمت Opus.
///
/// Opus با نرخ بیت پایین کیفیت گفتار خوبی می‌دهد و حجم را کم نگه می‌دارد؛
/// اگر دستگاه از Opus پشتیبانی نکند، پلاگین به کدک پیش‌فرض برمی‌گردد.
class VoiceService {
  final AudioRecorder _recorder = AudioRecorder();

  bool _isRecording = false;
  String? _currentPath;
  DateTime? _startedAt;

  bool get isRecording => _isRecording;
  String? get currentPath => _currentPath;

  /// نمونه‌های بلندی صدا در حین ضبط، برای کشیدن موج صدا.
  Stream<Amplitude> get amplitudeStream =>
      _recorder.onAmplitudeChanged(const Duration(milliseconds: 120));

  Future<String?> start() async {
    if (_isRecording) return _currentPath;
    if (!await _recorder.hasPermission()) return null;

    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, 'voice'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final path = p.join(dir.path, '${newId()}.opus');
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.opus, bitRate: 32000),
        path: path,
      );
      _currentPath = path;
      _startedAt = DateTime.now();
      _isRecording = true;
      return path;
    } catch (_) {
      _isRecording = false;
      return null;
    }
  }

  /// توقف ضبط و برگرداندن مسیر فایل و مدت‌زمان.
  Future<({String? path, int durationMs})> stop() async {
    if (!_isRecording) {
      return (path: null, durationMs: 0);
    }
    try {
      final path = await _recorder.stop();
      final duration = DateTime.now().difference(_startedAt ?? DateTime.now());
      _isRecording = false;
      return (path: path ?? _currentPath, durationMs: duration.inMilliseconds);
    } catch (_) {
      _isRecording = false;
      return (path: null, durationMs: 0);
    }
  }

  Future<void> cancel() async {
    try {
      if (_isRecording) await _recorder.cancel();
    } catch (_) {}
    _isRecording = false;
    final path = _currentPath;
    _currentPath = null;
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> dispose() async {
    try {
      await _recorder.dispose();
    } catch (_) {}
  }
}
