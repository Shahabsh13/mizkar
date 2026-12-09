import '../data/db/app_database.dart';
import '../data/repositories/file_repository.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/project_repository.dart';
import '../data/repositories/search_repository.dart';
import '../data/repositories/task_repository.dart';
import '../services/assistant/assistant_engine.dart';
import '../services/backup_service.dart';
import '../services/biometric_service.dart';
import '../services/file_store_service.dart';
import '../services/notification_service.dart';
import '../services/project_template_service.dart';
import '../services/speech_service.dart';
import '../services/text_extraction_service.dart';
import '../services/voice_service.dart';

/// دسترسی سراسری به سرویس‌ها.
///
/// اپ به‌قدر کافی کوچک است که یک locator ساده کافی باشد و نیازی به کتابخانهٔ
/// state management نباشد؛ همهٔ صفحه‌ها با `ValueListenableBuilder` روی
/// [AppEvents.revision] خودشان را تازه می‌کنند.
class Services {
  Services._();

  static final AppDatabase db = AppDatabase.instance;

  static final ItemRepository items = ItemRepository();
  static final TaskRepository tasks = TaskRepository();
  static final ProjectRepository projects = ProjectRepository();
  static final FileRepository files = FileRepository();
  static final SearchRepository search = SearchRepository();

  static final FileStoreService store = FileStoreService();
  static final TextExtractionService extraction = TextExtractionService();
  static final BackupService backup = BackupService();
  static final NotificationService notifications = NotificationService();
  static final BiometricService biometrics = BiometricService();
  static final VoiceService voice = VoiceService();
  static final SpeechService speech = SpeechService();
  static final AssistantEngine assistant = AssistantEngine();
  static final ProjectTemplateService projectTemplates =
      ProjectTemplateService();

  static Future<void> init() async {
    await db.database;

    final settings = await db.settings();
    biometrics.enabled = settings['biometric_lock'] == '1';

    // پاک‌سازی خودکار سطل بازیافت بعد از ۳۰ روز.
    await items.purgeExpiredTrash();

    await notifications.init();
  }
}
