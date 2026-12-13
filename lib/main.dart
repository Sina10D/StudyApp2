// نقطه‌ی شروع اپ.

import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'storage.dart';
import 'theme.dart';

Future<void> main() async {
  // لازمه چون قبل از runApp از ذخیره‌ساز دستگاه استفاده می‌کنیم
  WidgetsFlutterBinding.ensureInitialized();
  await appState.load();
  runApp(const StudyApp());
}

class StudyApp extends StatelessWidget {
  const StudyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // با عوض شدن تم (دکمه‌ی خورشید/ماه)، کل اپ دوباره ساخته می‌شه
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        title: 'دستیار دانشگاه',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: appState.themeMode,
        // کل اپ راست‌چین باشه
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const HomeShell(),
      ),
    );
  }
}
