// ویجت‌ها و توابع کمکی که چند صفحه ازشون استفاده می‌کنن.

import 'package:flutter/material.dart';

import '../storage.dart';

/// یه پنجره‌ی تأیید («آره / نه»). اگه کاربر «آره» بزنه true برمی‌گردونه.
Future<bool> confirmDialog(BuildContext context, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('نه'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('آره'),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// دکمه‌ی تعویض حالت روشن و تاریک (برای نوار بالای صفحه‌ها)
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final dark = appState.themeMode == ThemeMode.dark;
        return IconButton(
          tooltip: dark ? 'حالت روشن' : 'حالت تاریک',
          icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
          onPressed: appState.toggleTheme,
        );
      },
    );
  }
}

/// منوی انتخاب درس (با گزینه‌ی «بدون درس»)
class CoursePicker extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const CoursePicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButton<String?>(
      isExpanded: true,
      value: value,
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('بدون درس')),
        for (final c in appState.courses)
          DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
      ],
      onChanged: onChanged,
    );
  }
}
