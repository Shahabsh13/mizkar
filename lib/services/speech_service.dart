import 'package:speech_to_text/speech_to_text.dart' as stt;

/// تبدیل گفتار به متن برای دستورهای صوتی دستیار.
///
/// این سرویس فقط متن می‌دهد؛ فهم دستور همان موتور دستیار است. اگر سرویس
/// گفتار گوشی آماده نباشد یا زبان فارسی نصب نباشد، `false` برمی‌گردد و
/// کاربر می‌تواند متن را دستی بنویسد. اپ هرگز به این سرویس وابسته نیست.
class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _initialized = false;
  bool _available = false;
  bool _listening = false;

  bool get isListening => _listening;
  bool get isAvailable => _available;

  Future<bool> init() async {
    if (_initialized) return _available;
    _initialized = true;
    try {
      _available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _listening = false;
          }
        },
        onError: (_) => _listening = false,
      );
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  /// شروع شنیدن. متن نهایی به [onText] می‌رسد.
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  }) async {
    if (!await init()) return false;
    try {
      if (_speech.isListening) await _speech.stop();
      final locale = await _persianLocale();
      await _speech.listen(
        onResult: (result) => onText(result.recognizedWords, result.finalResult),
        listenOptions: stt.SpeechListenOptions(
          localeId: locale,
          partialResults: true,
          cancelOnError: true,
          listenMode: stt.ListenMode.confirmation,
          pauseFor: const Duration(seconds: 3),
          listenFor: const Duration(seconds: 30),
        ),
      );
      _listening = true;
      return true;
    } catch (_) {
      _listening = false;
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {}
    _listening = false;
  }

  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {}
    _listening = false;
  }

  /// کد زبان فارسی اگر روی گوشی نصب باشد، وگرنه `null` (زبان پیش‌فرض).
  Future<String?> _persianLocale() async {
    try {
      final locales = await _speech.locales();
      for (final locale in locales) {
        if (locale.localeId.toLowerCase().startsWith('fa')) {
          return locale.localeId;
        }
      }
    } catch (_) {}
    return null;
  }
}
