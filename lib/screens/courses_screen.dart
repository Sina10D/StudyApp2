// صفحه‌ی درس‌ها: لیست درس‌ها. درس جدید اضافه می‌کنی یا یکی رو باز می‌کنی.

import 'package:flutter/material.dart';

import '../jalali.dart';
import '../models.dart';
import '../storage.dart';
import '../widgets/common.dart';
import 'course_screen.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  Future<void> _addCourse(BuildContext context) async {
    // کنترلرها متن فیلدها رو نگه می‌دارن
    final nameCtrl = TextEditingController();
    final unitsCtrl = TextEditingController(text: '3');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('درس جدید'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'نام درس'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: unitsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'تعداد واحد'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('افزودن'),
          ),
        ],
      ),
    );

    final name = nameCtrl.text.trim();
    final units = int.tryParse(normalizeDigits(unitsCtrl.text.trim())) ?? 0;
    if (ok == true && name.isNotEmpty && units > 0) {
      appState.addCourse(name, units);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder هر وقت appState عوض بشه، این بخش رو دوباره می‌سازه
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final courses = appState.courses;
        final totalUnits = courses.fold<int>(0, (sum, c) => sum + c.units);

        return Scaffold(
          appBar: AppBar(
            title: const Text('درس‌های من'),
            actions: const [ThemeToggleButton()],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addCourse(context),
            icon: const Icon(Icons.add),
            label: const Text('درس جدید'),
          ),
          body: courses.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'هنوز درسی اضافه نکردی.\nبا دکمه‌ی «درس جدید» شروع کن.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('${courses.length} درس • مجموع $totalUnits واحد'),
                    ),
                    for (final c in courses) _CourseTile(course: c),
                  ],
                ),
        );
      },
    );
  }
}

class _CourseTile extends StatelessWidget {
  final Course course;
  const _CourseTile({required this.course});

  @override
  Widget build(BuildContext context) {
    final examCount = appState.examsOf(course.id).length;
    final average = appState.courseAverage(course.id);

    var subtitle = '${course.units} واحد • $examCount مجموعه سؤال';
    if (average != null) {
      subtitle += '\nمیانگین آزمون‌ها: ${(average / 5).toStringAsFixed(2)} از ۲۰';
    }

    return Card(
      child: ListTile(
        title: Text(course.name),
        subtitle: Text(subtitle),
        isThreeLine: average != null,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'حذف درس',
          onPressed: () async {
            final ok = await confirmDialog(
              context,
              'درس «${course.name}» با همه‌ی سؤال‌ها، نتیجه‌ها، کارها و رویدادهاش حذف بشه؟',
            );
            if (ok) appState.deleteCourse(course.id);
          },
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CourseScreen(courseId: course.id)),
        ),
      ),
    );
  }
}
