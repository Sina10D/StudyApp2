// صفحه‌ی یک درس: نمودار نمره‌ها، پیشرفت هر مبحث، مجموعه سؤال‌ها (وارد کردن از فایل)، تاریخچه.

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../exam_parser.dart';
import '../jalali.dart';
import '../models.dart';
import '../storage.dart';
import '../widgets/common.dart';
import '../widgets/progress_chart.dart';
import 'exam_screen.dart';

/// انتخاب کاربر تو پنجره‌ی شروع آزمون
class _StartChoice {
  final int minutes;
  final bool practice;
  const _StartChoice(this.minutes, this.practice);
}

class CourseScreen extends StatelessWidget {
  final String courseId;
  const CourseScreen({super.key, required this.courseId});

  /// انتخاب فایل سؤال، خوندن و ذخیره‌ی اون
  Future<void> _importFile(BuildContext context, Course course) async {
    final messenger = ScaffoldMessenger.of(context);

    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
      withData: true, // محتوای فایل رو مستقیم تو حافظه بده
    );
    if (picked == null || picked.files.isEmpty) return;

    final bytes = picked.files.single.bytes;
    if (bytes == null) {
      messenger.showSnackBar(const SnackBar(content: Text('فایل خونده نشد.')));
      return;
    }

    try {
      final parsed = ExamParser.parse(utf8.decode(bytes));
      appState.addExam(ExamSet(
        id: appState.newId(),
        courseId: course.id,
        title: parsed.title,
        questions: parsed.questions,
      ));
      messenger.showSnackBar(SnackBar(
        content: Text(
            '«${parsed.title}» با ${parsed.questions.length} سؤال اضافه شد.'),
      ));
    } on FormatException catch (e) {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('فایل مشکل داره'),
          content: Text(e.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('باشه'),
            ),
          ],
        ),
      );
    }
  }

  /// پرسیدن حالت آزمون (تایمردار یا تمرین) و شروع اون
  Future<void> _startExam(BuildContext context, ExamSet exam) async {
    final defaultMinutes = exam.questions.length < 5 ? 5 : exam.questions.length;
    final ctrl = TextEditingController(text: '$defaultMinutes');
    var practice = false;

    final choice = await showDialog<_StartChoice>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(exam.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${exam.questions.length} سؤال'),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('تایمردار')),
                  ButtonSegment(value: true, label: Text('تمرین')),
                ],
                selected: {practice},
                onSelectionChanged: (s) => setState(() => practice = s.first),
              ),
              const SizedBox(height: 12),
              if (practice)
                const Text(
                    'بعد از هر سؤال جواب درست و توضیحش رو می‌بینی. نتیجه‌ی تمرین تو معدل و نمودارها حساب نمی‌شه.')
              else
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'مدت آزمون (دقیقه)'),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () {
                if (practice) {
                  Navigator.pop(ctx, const _StartChoice(0, true));
                  return;
                }
                final m = int.tryParse(normalizeDigits(ctrl.text.trim())) ?? 0;
                if (m > 0) Navigator.pop(ctx, _StartChoice(m, false));
              },
              child: const Text('شروع'),
            ),
          ],
        ),
      ),
    );

    if (choice == null || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExamScreen(
          exam: exam,
          minutes: choice.minutes,
          practice: choice.practice,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final course = appState.courseById(courseId);
        if (course == null) return const Scaffold(body: SizedBox());

        final exams = appState.examsOf(courseId);
        final timed = appState.timedResultsOf(courseId);
        final history = appState.resultsOf(courseId);
        final average = appState.courseAverage(courseId);
        final titleStyle = Theme.of(context).textTheme.titleMedium;

        return Scaffold(
          appBar: AppBar(
            title: Text(course.name),
            actions: const [ThemeToggleButton()],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ---- نمودار نمره‌ی آزمون‌ها ----
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('روند نمره‌ها', style: titleStyle),
                      const SizedBox(height: 4),
                      Text(average == null
                          ? 'هنوز آزمون تایمردار ندادی.'
                          : '${timed.length} آزمون • میانگین ${(average / 5).toStringAsFixed(2)} از ۲۰'),
                      const SizedBox(height: 12),
                      ProgressChart(values: timed.map((r) => r.percent).toList()),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ---- پیشرفت هر مبحث ----
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('پیشرفت هر مبحث', style: titleStyle),
                      const SizedBox(height: 8),
                      _TopicProgress(courseId: courseId),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ---- مجموعه سؤال‌ها ----
              Row(
                children: [
                  Expanded(child: Text('آزمون‌ها', style: titleStyle)),
                  FilledButton.icon(
                    onPressed: () => _importFile(context, course),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('وارد کردن فایل سؤال'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (exams.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                      'هنوز فایل سؤالی وارد نکردی. فایل رو با هوش مصنوعی بساز و از دکمه‌ی بالا وارد کن.'),
                ),
              for (final e in exams)
                Card(
                  child: ListTile(
                    title: Text(e.title),
                    subtitle: Text('${e.questions.length} سؤال'),
                    leading: const Icon(Icons.play_circle_outline),
                    onTap: () => _startExam(context, e),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'حذف',
                      onPressed: () async {
                        final ok = await confirmDialog(
                            context, 'مجموعه‌ی «${e.title}» حذف بشه؟');
                        if (ok) appState.deleteExam(e.id);
                      },
                    ),
                  ),
                ),

              // ---- تاریخچه ----
              if (history.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('تاریخچه', style: titleStyle),
                const SizedBox(height: 8),
                for (final r in history.reversed.take(10))
                  Card(
                    child: ListTile(
                      title: Text(r.examTitle),
                      subtitle: Text(
                          '${JalaliDate.fromDateTime(r.date).formatLong()}${r.isTimed ? '' : ' • تمرین'}'),
                      trailing: Text('${r.percent.round()}٪',
                          style: titleStyle),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// نمودار پیشرفت یک مبحث؛ مبحث رو با چیپ‌ها انتخاب می‌کنی.
class _TopicProgress extends StatefulWidget {
  final String courseId;
  const _TopicProgress({required this.courseId});

  @override
  State<_TopicProgress> createState() => _TopicProgressState();
}

class _TopicProgressState extends State<_TopicProgress> {
  String? _topic;

  @override
  Widget build(BuildContext context) {
    final topics = appState.topicsOf(widget.courseId);
    if (topics.isEmpty) {
      return const Text(
          'بعد از اولین آزمون تایمردار، پیشرفت هر مبحث اینجا نشون داده می‌شه.');
    }

    final selected = (_topic != null && topics.contains(_topic)) ? _topic! : topics.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final t in topics)
              ChoiceChip(
                label: Text(t),
                selected: t == selected,
                onSelected: (_) => setState(() => _topic = t),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ProgressChart(values: appState.topicSeries(widget.courseId, selected)),
      ],
    );
  }
}
