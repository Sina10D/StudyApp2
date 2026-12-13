// صفحه‌ی آزمون. دو حالت داره:
//  - تایمردار: تایمر داره و جواب‌ها آخر آزمون نشون داده می‌شن
//  - تمرین: تایمر نداره و بعد از هر سؤال جواب درست و توضیحش رو می‌بینی

import 'dart:async';

import 'package:flutter/material.dart';

import '../exam_session.dart';
import '../models.dart';
import '../storage.dart';
import '../widgets/common.dart';
import '../widgets/matching_board.dart';
import 'result_screen.dart';

class ExamScreen extends StatefulWidget {
  final ExamSet exam;
  final int minutes; // فقط تو حالت تایمردار استفاده می‌شه
  final bool practice;

  const ExamScreen({
    super.key,
    required this.exam,
    required this.minutes,
    this.practice = false,
  });

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late final List<QuestionAttempt> _attempts;
  int _remaining = 0; // ثانیه‌های باقی‌مونده (فقط حالت تایمردار)
  Timer? _timer;
  int _current = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    // ترتیب سؤال‌ها هر بار تصادفیه
    _attempts = widget.exam.questions.map((q) => QuestionAttempt(q)).toList()
      ..shuffle();

    if (!widget.practice) {
      _remaining = widget.minutes * 60;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_remaining <= 1) {
          _finish();
          return;
        }
        setState(() => _remaining--);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// پایان آزمون: نمره‌دهی، ذخیره‌ی نتیجه و رفتن به صفحه‌ی نتیجه
  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    _timer?.cancel();

    final result =
        gradeExam(widget.exam, _attempts, practice: widget.practice);
    appState.addResult(result);

    final nav = Navigator.of(context);
    // اگه پنجره‌ای (مثلاً تأیید پایان) باز بود، اول بسته‌اش می‌کنیم
    nav.popUntil((route) => route is! PopupRoute);
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => ResultScreen(result: result, attempts: _attempts),
      ),
    );
  }

  Future<void> _confirmFinish() async {
    final unanswered = _attempts.where((a) => !a.isAnswered).length;
    final msg = unanswered == 0
        ? 'آزمون تموم بشه؟'
        : '$unanswered سؤال بی‌پاسخ مونده. آزمون تموم بشه؟';
    final ok = await confirmDialog(context, msg);
    if (ok && mounted) _finish();
  }

  /// ثبت پاسخ. تو حالت تمرین بلافاصله بررسی هم می‌شه.
  void _answer(QuestionAttempt a, VoidCallback apply) {
    if (a.checked) return; // بعد از بررسی دیگه عوض نمی‌شه
    setState(() {
      apply();
      if (widget.practice) a.checked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = _attempts[_current];
    final isLast = _current == _attempts.length - 1;
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');

    // PopScope جلوی خروج ناخواسته (دکمه‌ی برگشت) رو می‌گیره
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await confirmDialog(
            context, 'از آزمون خارج می‌شی؟ نتیجه‌ای ذخیره نمی‌شه.');
        if (leave && mounted) {
          _finished = true;
          _timer?.cancel();
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
              '${widget.practice ? 'تمرین • ' : ''}سؤال ${_current + 1} از ${_attempts.length}'),
          actions: [
            if (!widget.practice)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(
                    '$mm:$ss',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _remaining < 60 ? Colors.red : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(value: (_current + 1) / _attempts.length),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(a.question.topic,
                      style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 8),
                  Text(a.question.text,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  _buildAnswer(a),
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    OutlinedButton(
                      onPressed:
                          _current == 0 ? null : () => setState(() => _current--),
                      child: const Text('قبلی'),
                    ),
                    const Spacer(),
                    if (isLast)
                      FilledButton(
                        onPressed: _confirmFinish,
                        child: const Text('پایان'),
                      )
                    else
                      FilledButton(
                        onPressed: () => setState(() => _current++),
                        child: const Text('بعدی'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// بخش پاسخ‌دادن، بسته به نوع سؤال
  Widget _buildAnswer(QuestionAttempt a) {
    final q = a.question;

    switch (q.type) {
      case QType.mcq:
        return Column(
          children: [
            for (final i in a.optionOrder)
              _choice(
                q.options[i],
                a.selectedOption == i,
                () => _answer(a, () => a.selectedOption = i),
                mark: !a.checked
                    ? null
                    : (i == q.answerIndex
                        ? true
                        : (a.selectedOption == i ? false : null)),
              ),
            if (a.checked) _feedback(a),
          ],
        );

      case QType.truefalse:
        return Column(
          children: [
            _choice(
              'درست',
              a.selectedBool == true,
              () => _answer(a, () => a.selectedBool = true),
              mark: !a.checked
                  ? null
                  : (q.answerBool
                      ? true
                      : (a.selectedBool == true ? false : null)),
            ),
            _choice(
              'نادرست',
              a.selectedBool == false,
              () => _answer(a, () => a.selectedBool = false),
              mark: !a.checked
                  ? null
                  : (!q.answerBool
                      ? true
                      : (a.selectedBool == false ? false : null)),
            ),
            if (a.checked) _feedback(a),
          ],
        );

      case QType.matching:
        return Column(
          children: [
            // key باعث می‌شه برای هر سؤال یه صفحه‌ی وصل‌کردن جدا ساخته بشه
            MatchingBoard(
              key: ObjectKey(a),
              attempt: a,
              locked: a.checked,
              showResult: a.checked,
              onChanged: () => setState(() {}),
            ),
            if (widget.practice && !a.checked)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: FilledButton(
                  onPressed: a.matches.length == q.pairs.length
                      ? () => setState(() => a.checked = true)
                      : null,
                  child: const Text('بررسی'),
                ),
              ),
            if (a.checked) _feedback(a),
          ],
        );
    }
  }

  /// یک گزینه‌ی قابل انتخاب.
  /// mark: null = بدون بازخورد ، true = جواب درست ، false = جواب اشتباه کاربر
  Widget _choice(String label, bool selected, VoidCallback onTap, {bool? mark}) {
    final cs = Theme.of(context).colorScheme;
    Color? color = selected ? cs.primaryContainer : null;
    var icon =
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked;
    if (mark == true) {
      color = Colors.green.withOpacity(0.25);
      icon = Icons.check_circle;
    } else if (mark == false) {
      color = Colors.red.withOpacity(0.25);
      icon = Icons.cancel;
    }
    return Card(
      color: color,
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: onTap,
      ),
    );
  }

  /// پیام درست یا غلط بودن و توضیح (تو حالت تمرین)
  Widget _feedback(QuestionAttempt a) {
    final ok = a.score() == 1.0;
    return Card(
      color: (ok ? Colors.green : Colors.red).withOpacity(0.15),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ok ? 'درسته!' : 'اشتباه بود',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (!ok && a.question.type == QType.matching) ...[
              const SizedBox(height: 8),
              const Text('جفت‌های درست:'),
              Text(a.correctAnswerText()),
            ],
            if (a.question.explanation.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(a.question.explanation),
            ],
          ],
        ),
      ),
    );
  }
}
