// صفحه‌ی رویدادها: امتحان‌ها، کوییزها، تحویل تمرین‌ها و برنامه‌ی کلاسی هفتگی.

import 'package:flutter/material.dart';

import '../jalali.dart';
import '../planner_models.dart';
import '../storage.dart';
import '../widgets/common.dart';
import '../widgets/jalali_picker.dart';

IconData _iconOf(EventType t) => switch (t) {
      EventType.midterm || EventType.finalExam => Icons.school,
      EventType.quiz => Icons.quiz,
      EventType.assignment => Icons.assignment,
      EventType.classWeekly => Icons.class_,
    };

class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  Future<void> _addEvent(BuildContext context) async {
    final e = await showDialog<EventItem>(
      context: context,
      builder: (_) => const _EventDialog(),
    );
    if (e != null) appState.addEvent(e);
  }

  Widget _tile(EventItem e, String subtitle) {
    return Card(
      child: ListTile(
        leading: Icon(_iconOf(e.type)),
        title: Text(e.title),
        subtitle: Text(subtitle),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'حذف',
          onPressed: () => appState.deleteEvent(e.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final titleStyle = Theme.of(context).textTheme.titleMedium;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        int daysLeft(DateTime d) =>
            DateTime(d.year, d.month, d.day).difference(today).inDays;

        String subtitleOf(EventItem e) {
          final parts = <String>[e.type.label];
          final c = appState.courseById(e.courseId);
          if (c != null) parts.add(c.name);
          if (e.date != null) {
            parts.add(JalaliDate.fromDateTime(e.date!).formatLong());
            if (e.startMinutes != null) parts.add(formatMinutes(e.startMinutes!));
            parts.add(daysLeftText(daysLeft(e.date!)));
          }
          return parts.join(' • ');
        }

        final dated = appState.events
            .where((e) => e.type != EventType.classWeekly && e.date != null)
            .toList();
        final upcoming = dated.where((e) => daysLeft(e.date!) >= 0).toList()
          ..sort((a, b) => a.date!.compareTo(b.date!));
        final past = dated.where((e) => daysLeft(e.date!) < 0).toList()
          ..sort((a, b) => b.date!.compareTo(a.date!));

        // کلاس‌های هفتگی بر اساس روز هفته
        final byDay = <int, List<EventItem>>{};
        for (final e in appState.events) {
          if (e.type == EventType.classWeekly && e.weekday != null) {
            byDay.putIfAbsent(e.weekday!, () => []).add(e);
          }
        }
        for (final list in byDay.values) {
          list.sort((a, b) => (a.startMinutes ?? 0).compareTo(b.startMinutes ?? 0));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('رویدادها'),
            actions: const [ThemeToggleButton()],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addEvent(context),
            icon: const Icon(Icons.add),
            label: const Text('رویداد جدید'),
          ),
          body: appState.events.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'هنوز رویدادی ثبت نکردی.\nامتحان‌ها، کوییزها، تحویل تمرین‌ها و کلاس‌های هفتگی رو اینجا اضافه کن.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  children: [
                    if (upcoming.isNotEmpty) ...[
                      Text('پیش‌رو', style: titleStyle),
                      const SizedBox(height: 8),
                      for (final e in upcoming) _tile(e, subtitleOf(e)),
                    ],
                    if (byDay.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('برنامه‌ی کلاسی هفتگی', style: titleStyle),
                      const SizedBox(height: 8),
                      for (final wd in persianWeekOrder)
                        if (byDay[wd] != null) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 4),
                            child: Text(weekdayNames[wd]!),
                          ),
                          for (final e in byDay[wd]!)
                            _tile(
                              e,
                              [
                                if (e.startMinutes != null)
                                  e.endMinutes != null
                                      ? '${formatMinutes(e.startMinutes!)} تا ${formatMinutes(e.endMinutes!)}'
                                      : formatMinutes(e.startMinutes!),
                                if (appState.courseById(e.courseId) != null)
                                  appState.courseById(e.courseId)!.name,
                              ].join(' • '),
                            ),
                        ],
                    ],
                    if (past.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('گذشته', style: titleStyle),
                      const SizedBox(height: 8),
                      for (final e in past.take(5))
                        Opacity(opacity: 0.6, child: _tile(e, subtitleOf(e))),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

/// پنجره‌ی افزودن رویداد
class _EventDialog extends StatefulWidget {
  const _EventDialog();

  @override
  State<_EventDialog> createState() => _EventDialogState();
}

class _EventDialogState extends State<_EventDialog> {
  EventType _type = EventType.midterm;
  final _titleCtrl = TextEditingController();
  String? _courseId;
  DateTime? _date;
  int _weekday = 6; // شنبه
  int? _start;
  int? _end;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  /// انتخاب ساعت؛ نتیجه به صورت دقیقه از نیمه‌شب برمی‌گرده
  Future<int?> _pickTime(int? initial) async {
    final t = await showTimePicker(
      context: context,
      initialTime: initial == null
          ? const TimeOfDay(hour: 8, minute: 0)
          : TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (t == null) return null;
    return t.hour * 60 + t.minute;
  }

  void _save() {
    final weekly = _type == EventType.classWeekly;
    if (weekly && _start == null) {
      setState(() => _error = 'ساعت شروع کلاس رو انتخاب کن.');
      return;
    }
    if (!weekly && _date == null) {
      setState(() => _error = 'تاریخ رو انتخاب کن.');
      return;
    }

    var title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      final course = appState.courseById(_courseId);
      title = course == null ? _type.label : '${_type.label} ${course.name}';
    }

    Navigator.pop(
      context,
      EventItem(
        id: appState.newId(),
        type: _type,
        title: title,
        courseId: _courseId,
        date: weekly ? null : _date,
        weekday: weekly ? _weekday : null,
        startMinutes: _start,
        endMinutes: weekly ? _end : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weekly = _type == EventType.classWeekly;

    return AlertDialog(
      title: const Text('رویداد جدید'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButton<EventType>(
              isExpanded: true,
              value: _type,
              items: [
                for (final t in EventType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _type = v;
                    _error = null;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'عنوان (اختیاری)'),
            ),
            const SizedBox(height: 12),
            const Text('درس'),
            CoursePicker(
              value: _courseId,
              onChanged: (v) => setState(() => _courseId = v),
            ),
            const SizedBox(height: 12),
            if (weekly) ...[
              DropdownButton<int>(
                isExpanded: true,
                value: _weekday,
                items: [
                  for (final wd in persianWeekOrder)
                    DropdownMenuItem(value: wd, child: Text(weekdayNames[wd]!)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _weekday = v);
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final v = await _pickTime(_start);
                        if (v != null) setState(() => _start = v);
                      },
                      child: Text(_start == null
                          ? 'ساعت شروع'
                          : 'شروع ${formatMinutes(_start!)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final v = await _pickTime(_end);
                        if (v != null) setState(() => _end = v);
                      },
                      child: Text(_end == null
                          ? 'ساعت پایان'
                          : 'پایان ${formatMinutes(_end!)}'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await pickJalaliDate(context, initial: _date);
                  if (d != null) setState(() => _date = d);
                },
                icon: const Icon(Icons.event),
                label: Text(_date == null
                    ? 'انتخاب تاریخ'
                    : JalaliDate.fromDateTime(_date!).formatLong()),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final v = await _pickTime(_start);
                  if (v != null) setState(() => _start = v);
                },
                icon: const Icon(Icons.schedule),
                label: Text(_start == null
                    ? 'ساعت (اختیاری)'
                    : formatMinutes(_start!)),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(onPressed: _save, child: const Text('ذخیره')),
      ],
    );
  }
}
