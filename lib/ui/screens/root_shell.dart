import 'package:flutter/material.dart';

import '../../core/services.dart';
import '../widgets/assistant_sheet.dart';
import 'home_screen.dart';
import 'item_editor_screen.dart';
import 'library_screen.dart';
import 'projects_screen.dart';
import 'settings_screen.dart';

/// پوستهٔ اصلی: سه تب، دکمهٔ `+` در مرکز نوار پایین و دستیار شناور.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _labels = ['خانه', 'پروژه‌ها', 'کتابخانه', 'بیشتر'];
  static const _outlinedIcons = [
    Icons.home_outlined,
    Icons.folder_open_outlined,
    Icons.library_books_outlined,
    Icons.more_horiz,
  ];
  static const _solidIcons = [
    Icons.home,
    Icons.folder,
    Icons.library_books,
    Icons.more_horiz,
  ];

  Future<void> _capture() async {
    final item = await Services.items.create();
    if (!mounted) return;
    await openItemEditor(context, item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: const [
              HomeScreen(),
              ProjectsScreen(),
              LibraryScreen(),
              SettingsScreen(),
            ],
          ),
          Positioned(
            right: 18,
            bottom: 14,
            child: FloatingActionButton.small(
              heroTag: 'assistant',
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              onPressed: () => AssistantSheet.show(context),
              child: const Icon(Icons.auto_awesome, size: 18),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        heroTag: 'capture',
        onPressed: _capture,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 68,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            Expanded(child: _navItem(0)),
            Expanded(child: _navItem(1)),
            const SizedBox(width: 76),
            Expanded(child: _navItem(2)),
            Expanded(child: _navItem(3)),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index) {
    final selected = _index == index;
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : const Color(0xFF9A9A9A);
    return InkWell(
      onTap: () => setState(() => _index = index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            selected ? _solidIcons[index] : _outlinedIcons[index],
            size: 21,
            color: color,
          ),
          const SizedBox(height: 3),
          Text(
            _labels[index],
            style: TextStyle(
              fontSize: 10.5,
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
