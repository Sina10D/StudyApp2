// داشبورد: یادآوری امتحان‌ها، کارهای باقی‌مونده، رویدادهای نزدیک، نمودار نمره‌ها،
// معدل وزنی و ضعیف‌ترین مبحث‌ها.

import 'package:flutter/material.dart';

import '../jalali.dart';
import '../planner_models.dart';
import '../storage.dart';
import '../widgets/common.dart';
import '../widgets/progress_chart.dart';

/// یک کارت با عنوان و آیکون برای هر بخش داشبورد
Widget _section(
    BuildContext context, String title, IconData icon, List<Widget> children) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        int daysLeft(DateTime d) =>
            DateTime(d.year, d.month, d.day).difference(today).inDays;

        // ---- یادآوری: امتحان‌های اصلی که تا یک هفته‌ی دیگه‌ان ----
        final reminders = [
          for (final e in appState.events)
            if (e.type.isMainExam &&
                e.date != null &&
                daysLeft(e.date!) >= 0 &&
                daysLeft(e.date!) <= 7)
              e,
        ]..sort((a, b) => a.date!.compareTo(b.date!));

        // ---- کارهای باقی‌مونده (مهم‌ترها اول) ----
        final pending = appState.tasks.where((t) => !t.done).toList()
          ..sort((a, b) {
            final p = b.priority.compareTo(a.priority);
            return p != 0 ? p : a.createdAt.compareTo(b.createdAt);
          });

        // ---- رویدادهای نزدیک (بدون کلاس‌های هفتگی) ----
        final upcoming = appState.events
            .where((e) =>
                e.type != EventType.classWeekly &&
                e.date != null &&
                daysLeft(e.date!) >= 0)
            .toList()
          ..sort((a, b) => a.date!.compareTo(b.date!));

        // ---- نمره‌ی آخرین آزمون‌های تایمردار ----
        final timed = appState.results.where((r) => r.isTimed).toList();
        final recent =
            timed.length > 10 ? timed.sublist(timed.length - 10) : timed;

        // ---- معدل ----
        final avg20 = appState.weightedAverage20();
        final gradedCourses = [
          for (final c in appState.courses)
            if (appState.courseAverage(c.id) != null) c,
        ];

        final weak = appState.weakTopics();

        return Scaffold(
          appBar: AppBar(
            title: const Text('داشبورد'),
            actions: const [ThemeToggleButton()],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              // یادآوری‌ها
              for (final e in reminders)
                Card(
                  color: daysLeft(e.date!) <= 3
                      ? cs.errorContainer
                      : cs.tertiaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.alarm),
                    title: Text(e.title),
                    subtitle: Text(
                        '${JalaliDate.fromDateTime(e.date!).formatLong()} • ${daysLeftText(daysLeft(e.date!))}'),
                  ),
                ),

              // کارها
              _section(context, 'کارهای باقی‌مونده', Icons.checklist, [
                if (pending.isEmpty)
                  const Text('کار باقی‌مونده‌ای نداری.')
                else
                  for (final t in pending.take(5))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Checkbox(
                        value: false,
                        onChanged: (_) => appState.toggleTask(t.id),
                      ),
                      title: Text(t.title),
                      subtitle: appState.courseById(t.courseId) == null
                          ? null
                          : Text(appState.courseById(t.courseId)!.name),
                    ),
                if (pending.length > 5) Text('و ${pending.length - 5} کار دیگه'),
              ]),

              // رویدادهای نزدیک
              _section(context, 'رویدادهای نزدیک', Icons.event, [
                if (upcoming.isEmpty)
                  const Text('رویداد پیش‌رویی ثبت نشده.')
                else
                  for (final e in upcoming.take(5))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(e.title),
                      subtitle: Text(
                          '${e.type.label} • ${JalaliDate.fromDateTime(e.date!).formatLong()}'),
                      trailing: Text(daysLeftText(daysLeft(e.date!))),
                    ),
              ]),

              // نمودار نمره‌ها
              _section(context, 'نمره‌ی آخرین آزمون‌ها', Icons.show_chart, [
                if (recent.isEmpty)
                  const Text('هنوز آزمون تایمردار نداده‌ای.')
                else
                  ProgressChart(values: recent.map((r) => r.percent).toList()),
              ]),

              // معدل
              _section(context, 'معدل آزمون‌های اپ', Icons.grade, [
                if (avg20 == null)
                  const Text('هنوز آزمون تایمردار نداده‌ای.')
                else ...[
                  Text(
                    'معدل وزنی: ${avg20.toStringAsFixed(2)} از ۲۰',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  for (final c in gradedCourses)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(child: Text(c.name)),
                          Text(
                              '${(appState.courseAverage(c.id)! / 5).toStringAsFixed(2)} • ${c.units} واحد'),
                        ],
                      ),
                    ),
                ],
              ]),

              // مبحث‌های ضعیف
              _section(context, 'ضعیف‌ترین مبحث‌ها', Icons.trending_down, [
                if (weak.isEmpty)
                  const Text('مبحث ضعیفی (زیر ۶۰٪) ثبت نشده.')
                else
                  for (final w in weak)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(w.topic),
                      subtitle: Text(w.courseName),
                      trailing: Text('${w.percent.round()}٪'),
                    ),
              ]),
            ],
          ),
        );
      },
    );
  }
}
