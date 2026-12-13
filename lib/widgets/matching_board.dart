// صفحه‌ی وصل‌کردن: دو ستون کارت. روی یک کارت سمت راست ضربه بزن، بعد روی جفتش سمت چپ.
// با ضربه روی یک کارت وصل‌شده، اتصالش برداشته می‌شه.

import 'package:flutter/material.dart';

import '../exam_session.dart';

class MatchingBoard extends StatefulWidget {
  final QuestionAttempt attempt;

  /// وقتی true باشه دیگه نمی‌شه جفت‌ها رو عوض کرد (بعد از بررسی تو حالت تمرین)
  final bool locked;

  /// وقتی true باشه کنار هر کارت چپ، درست یا غلط بودن جفتش نشون داده می‌شه
  final bool showResult;

  /// بعد از هر تغییر صدا زده می‌شه تا صفحه‌ی بالایی هم به‌روز بشه
  final VoidCallback onChanged;

  const MatchingBoard({
    super.key,
    required this.attempt,
    required this.locked,
    required this.showResult,
    required this.onChanged,
  });

  @override
  State<MatchingBoard> createState() => _MatchingBoardState();
}

class _MatchingBoardState extends State<MatchingBoard> {
  /// اندیس کارت انتخاب‌شده‌ی ستون اول که منتظر جفتشه
  int? _pending;

  static const _colors = [
    Color(0xFFE57373),
    Color(0xFF64B5F6),
    Color(0xFF81C784),
    Color(0xFFFFB74D),
    Color(0xFFBA68C8),
    Color(0xFF4DB6AC),
    Color(0xFFA1887F),
    Color(0xFFF06292),
  ];

  Color _colorOf(int i) => _colors[i % _colors.length];

  void _tapLeft(int i) {
    if (widget.locked) return;
    final matches = widget.attempt.matches;
    setState(() {
      if (matches.containsKey(i)) {
        // کارت وصل‌شده: اتصالش رو بردار و دوباره منتظر جفت باش
        matches.remove(i);
        _pending = i;
      } else {
        _pending = _pending == i ? null : i;
      }
    });
    widget.onChanged();
  }

  void _tapRight(String right) {
    if (widget.locked) return;
    final matches = widget.attempt.matches;
    setState(() {
      final p = _pending;
      if (p != null) {
        matches[p] = right;
        _pending = null;
      } else {
        // کارت سمت چپ که به این وصل بوده رو آزاد کن
        final owner = matches.entries
            .where((e) => e.value == right)
            .map((e) => e.key)
            .toList();
        for (final k in owner) {
          matches.remove(k);
        }
      }
    });
    widget.onChanged();
  }

  Widget _card({
    required String text,
    required VoidCallback onTap,
    Color? fill,
    bool highlighted = false,
    Widget? trailing,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: fill ?? cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: highlighted ? cs.primary : cs.outlineVariant,
            width: highlighted ? 2.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(child: Text(text)),
                if (trailing != null) trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.attempt;
    final pairs = a.question.pairs;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ستون اول: آیتم‌های سؤال
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < pairs.length; i++)
                _card(
                  text: pairs[i][0],
                  highlighted: _pending == i,
                  fill: a.matches.containsKey(i)
                      ? _colorOf(i).withOpacity(0.35)
                      : null,
                  onTap: () => _tapLeft(i),
                  trailing: widget.showResult
                      ? Icon(
                          a.matches[i] == pairs[i][1]
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: a.matches[i] == pairs[i][1]
                              ? Colors.green
                              : Colors.red,
                        )
                      : null,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // ستون دوم: جفت‌های ممکن (به ترتیب تصادفی)
        Expanded(
          child: Column(
            children: [
              for (final r in a.shuffledRights)
                _card(
                  text: r,
                  fill: _fillOfRight(r),
                  onTap: () => _tapRight(r),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// رنگ کارت سمت دوم = رنگ کارتی از ستون اول که بهش وصله
  Color? _fillOfRight(String right) {
    for (final e in widget.attempt.matches.entries) {
      if (e.value == right) return _colorOf(e.key).withOpacity(0.35);
    }
    return null;
  }
}
