// منطق یک بار آزمون دادن: پاسخ‌های کاربر، نمره‌دهی و ساخت نتیجه.
// این فایل هیچ ظاهری (UI) نداره و فقط منطقه.

import 'models.dart';
import 'storage.dart';

/// وضعیت یک سؤال در حین آزمون: کاربر چی انتخاب کرده و ترتیب نمایش گزینه‌ها
class QuestionAttempt {
  final Question question;

  /// ترتیب نمایش گزینه‌ها (اندیس‌های واقعی گزینه‌ها، شافل‌شده) - برای mcq
  late final List<int> optionOrder;

  /// گزینه‌های سمت راست matching، شافل‌شده و بدون تکرار
  late final List<String> shuffledRights;

  int? selectedOption; // اندیس واقعی گزینه‌ی انتخاب‌شده (mcq)
  bool? selectedBool; // truefalse
  final Map<int, String> matches = {}; // اندیس جفت -> متنی که کاربر انتخاب کرده
  bool checked = false; // تو حالت تمرین: جواب این سؤال بررسی شده؟

  QuestionAttempt(this.question) {
    optionOrder = List.generate(question.options.length, (i) => i)..shuffle();
    shuffledRights = question.pairs.map((p) => p[1]).toSet().toList()..shuffle();
  }

  bool get isAnswered {
    switch (question.type) {
      case QType.mcq:
        return selectedOption != null;
      case QType.truefalse:
        return selectedBool != null;
      case QType.matching:
        return matches.isNotEmpty;
    }
  }

  /// امتیاز این سؤال بین ۰ و ۱.
  /// matching نمره‌ی جزئی داره: مثلاً ۳ جفت از ۴ جفت درست = ۰.۷۵
  double score() {
    final q = question;
    if (q.type == QType.mcq) {
      return selectedOption == q.answerIndex ? 1.0 : 0.0;
    }
    if (q.type == QType.truefalse) {
      return selectedBool == q.answerBool ? 1.0 : 0.0;
    }
    var correct = 0;
    for (var i = 0; i < q.pairs.length; i++) {
      if (matches[i] == q.pairs[i][1]) correct++;
    }
    return correct / q.pairs.length;
  }

  /// متن جواب کاربر برای نمایش تو صفحه‌ی نتیجه
  String yourAnswerText() {
    final q = question;
    if (q.type == QType.mcq) {
      final s = selectedOption;
      return s == null ? 'بدون پاسخ' : q.options[s];
    }
    if (q.type == QType.truefalse) {
      final b = selectedBool;
      return b == null ? 'بدون پاسخ' : (b ? 'درست' : 'نادرست');
    }
    return [
      for (var i = 0; i < q.pairs.length; i++)
        '${q.pairs[i][0]}  ←  ${matches[i] ?? '—'}',
    ].join('\n');
  }

  /// متن جواب درست
  String correctAnswerText() {
    final q = question;
    if (q.type == QType.mcq) return q.options[q.answerIndex];
    if (q.type == QType.truefalse) return q.answerBool ? 'درست' : 'نادرست';
    return [
      for (final p in q.pairs) '${p[0]}  ←  ${p[1]}',
    ].join('\n');
  }
}

/// نمره‌دهی کل آزمون و ساخت ExamResult (کل سؤال‌ها وزن برابر دارن)
ExamResult gradeExam(ExamSet exam, List<QuestionAttempt> attempts,
    {bool practice = false}) {
  var earned = 0.0;
  final topics = <String, List<double>>{};

  for (final a in attempts) {
    final s = a.score();
    earned += s;
    final t = topics.putIfAbsent(a.question.topic, () => [0.0, 0.0]);
    t[0] += s;
    t[1] += 1;
  }

  final total = attempts.length.toDouble();
  return ExamResult(
    id: appState.newId(),
    courseId: exam.courseId,
    examTitle: exam.title,
    date: DateTime.now(),
    percent: total == 0 ? 0.0 : earned / total * 100,
    earned: earned,
    total: total,
    topics: topics,
    mode: practice ? 'practice' : 'exam',
  );
}
