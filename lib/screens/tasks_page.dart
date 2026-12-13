// صفحه‌ی کارهای روزانه: عنوان، درس، اولویت و یادداشت.

import 'package:flutter/material.dart';

import '../planner_models.dart';
import '../storage.dart';
import '../widgets/common.dart';

const _priorityLabels = ['کم', 'متوسط', 'زیاد'];
const _priorityColors = [Colors.green, Colors.orange, Colors.red];

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  Future<void> _addTask(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String? courseId;
    var priority = 1;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('کار جدید'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'عنوان'),
                ),
                const SizedBox(height: 12),
                const Text('درس'),
                CoursePicker(
                  value: courseId,
                  onChanged: (v) => setState(() => courseId = v),
                ),
                const SizedBox(height: 12),
                const Text('اولویت'),
                const SizedBox(height: 4),
                SegmentedButton<int>(
                  segments: [
                    for (var i = 0; i < 3; i++)
                      ButtonSegment(value: i, label: Text(_priorityLabels[i])),
                  ],
                  selected: {priority},
                  onSelectionChanged: (s) => setState(() => priority = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'یادداشت (اختیاری)'),
                ),
              ],
            ),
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
      ),
    );

    final title = titleCtrl.text.trim();
    if (ok == true && title.isNotEmpty) {
      appState.addTask(TaskItem(
        id: appState.newId(),
        title: title,
        courseId: courseId,
        priority: priority,
        note: noteCtrl.text.trim(),
        createdAt: DateTime.now(),
      ));
    }
  }

  Widget _tile(TaskItem t) {
    final course = appState.courseById(t.courseId);
    final subtitle = [
      if (course != null) course.name,
      if (t.note.isNotEmpty) t.note,
    ].join(' • ');

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: t.done,
          onChanged: (_) => appState.toggleTask(t.id),
        ),
        title: Text(
          t.title,
          style: t.done
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _priorityColors[t.priority],
                shape: BoxShape.circle,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'حذف',
              onPressed: () => appState.deleteTask(t.id),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final pending = appState.tasks.where((t) => !t.done).toList()
          ..sort((a, b) {
            final p = b.priority.compareTo(a.priority);
            return p != 0 ? p : a.createdAt.compareTo(b.createdAt);
          });
        final done = appState.tasks.where((t) => t.done).toList();
        final titleStyle = Theme.of(context).textTheme.titleMedium;

        return Scaffold(
          appBar: AppBar(
            title: const Text('کارهای روزانه'),
            actions: const [ThemeToggleButton()],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addTask(context),
            icon: const Icon(Icons.add),
            label: const Text('کار جدید'),
          ),
          body: appState.tasks.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'هنوز کاری ثبت نکردی.\nبا دکمه‌ی «کار جدید» شروع کن.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  children: [
                    if (pending.isNotEmpty) ...[
                      Text('باقی‌مونده (${pending.length})', style: titleStyle),
                      const SizedBox(height: 8),
                      for (final t in pending) _tile(t),
                    ],
                    if (done.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('انجام‌شده (${done.length})', style: titleStyle),
                      const SizedBox(height: 8),
                      for (final t in done) _tile(t),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
