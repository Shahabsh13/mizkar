import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/app_events.dart';
import '../../core/dates.dart';
import '../../core/services.dart';
import '../../core/utils.dart';
import '../../data/models/item.dart';

/// تب «بیشتر»: پشتیبان‌گیری، بازیابی، سطل بازیافت و امنیت.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  int? _storageBytes;

  @override
  void initState() {
    super.initState();
    _loadStorage();
  }

  Future<void> _loadStorage() async {
    final bytes = await Services.files.totalBytes();
    if (mounted) setState(() => _storageBytes = bytes);
  }

  Future<void> _createBackup() async {
    setState(() => _busy = true);
    try {
      final file = await Services.backup.createBackup();
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'پشتیبان میزکار',
        text: 'نسخهٔ پشتیبان میزکار',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پشتیبان ساخته شد: ${file.path.split('/').last}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ساخت پشتیبان ناموفق بود: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openRestore() async {
    final backups = await Services.backup.backups();
    if (!mounted) return;
    if (backups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('پشتیبانی پیدا نشد. اول یک نسخه بسازید.'),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('بازیابی از پشتیبان'),
            ),
            for (final file in backups)
              ListTile(
                leading: const Icon(Icons.archive_outlined),
                title: Text(file.path.split('/').last),
                subtitle: Text(
                  formatBytes(file.lengthSync()),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await _restore(file);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore(File file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('بازیابی داده‌ها؟'),
        content: const Text(
          'داده‌های فعلی با محتوای این پشتیبان جایگزین می‌شوند. این کار '
          'قابل بازگشت نیست.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('بازیابی'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await Services.backup.restoreFrom(file);
      AppEvents.bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بازیابی کامل شد')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('بازیابی ناموفق بود: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final supported = await Services.biometrics.canAuthenticate();
      if (!supported) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('این دستگاه از قفل بیومتریک پشتیبانی نمی‌کند.'),
          ),
        );
        return;
      }
      final ok = await Services.biometrics.authenticate();
      if (!ok) return;
    }
    await Services.db.setSetting('biometric_lock', value ? '1' : '0');
    Services.biometrics.enabled = value;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<int>(
        valueListenable: AppEvents.revision,
        builder: (context, _, __) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'بیشتر',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (_busy) const LinearProgressIndicator(minHeight: 2),
              _sectionTitle(context, 'داده‌ها'),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('ساخت نسخهٔ پشتیبان'),
                subtitle: Text(
                  'دیتابیس و همهٔ فایل‌ها در یک فایل زیپ',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: _busy ? null : _createBackup,
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('بازیابی از پشتیبان'),
                onTap: _busy ? null : _openRestore,
              ),
              ListTile(
                leading: const Icon(Icons.delete_sweep_outlined),
                title: const Text('سطل بازیافت'),
                subtitle: Text(
                  'موارد حذف‌شده بعد از ۳۰ روز خودکار پاک می‌شوند',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: _busy ? null : _openTrash,
              ),
              const Divider(height: 28),
              _sectionTitle(context, 'امنیت و یادآور'),
              SwitchListTile(
                secondary: const Icon(Icons.fingerprint),
                title: const Text('قفل بیومتریک'),
                subtitle: Text(
                  'هر بار بازگشت به برنامه تأیید هویت می‌خواهد',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: Services.biometrics.enabled,
                onChanged: _busy ? null : _toggleBiometric,
              ),
              ListTile(
                leading: const Icon(Icons.alarm_on_outlined),
                title: const Text('مجوز آلارم‌ها'),
                subtitle: Text(
                  'برای یادآور دقیق تسک‌ها لازم است',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => Services.notifications.requestPermissions(),
              ),
              const Divider(height: 28),
              _sectionTitle(context, 'فضای ذخیره‌سازی'),
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: const Text('حجم فایل‌های ذخیره‌شده'),
                subtitle: Text(
                  _storageBytes == null
                      ? 'در حال محاسبه…'
                      : formatBytes(_storageBytes!),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: _loadStorage,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Text(
                  'میزکار ۰.۱ — داده‌ها فقط روی همین دستگاه ذخیره می‌شوند. '
                  'برای جابه‌جایی گوشی، از نسخهٔ پشتیبان استفاده کنید.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
      child: Text(title, style: Theme.of(context).textTheme.bodySmall),
    );
  }

  Future<void> _openTrash() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _TrashSheet(),
    );
  }
}

class _TrashSheet extends StatelessWidget {
  const _TrashSheet();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFBFAF7),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: FutureBuilder<List<Item>>(
            future: Services.items.trash(),
            builder: (context, snapshot) {
              final items = snapshot.data ?? const <Item>[];
              return ListView(
                controller: controller,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'سطل بازیافت',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'سطل بازیافت خالی است.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else
                    for (final item in items)
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(item.displayTitle),
                        subtitle: Text(
                          item.deletedAt == null
                              ? ''
                              : 'حذف‌شده در ${DualDate.jalaliShort(item.deletedAt!)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'بازگردانی',
                              icon: const Icon(Icons.restore),
                              onPressed: () async {
                                await Services.items.restore(item.id);
                                if (context.mounted) Navigator.pop(context);
                              },
                            ),
                            IconButton(
                              tooltip: 'حذف دائمی',
                              icon: const Icon(Icons.delete_forever),
                              onPressed: () async {
                                await Services.items.deleteForever(item.id);
                                if (context.mounted) Navigator.pop(context);
                              },
                            ),
                          ],
                        ),
                      ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
