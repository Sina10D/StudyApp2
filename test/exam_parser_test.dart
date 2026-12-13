// تست‌های خودکار. اجرا: flutter test
//
// اگه بعد از flutter create فایل test/widget_test.dart هم ساخته شد، پاکش کن؛
// چون به اپ قدیمی (MyApp) وابسته‌ست و اینجا وجود نداره.

import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/exam_parser.dart';
import 'package:study_app/jalali.dart';
import 'package:study_app/models.dart';

const _valid = '''
{
  "title": "تست",
  "questions": [
    {"type": "mcq", "topic": "الف", "question": "q1", "options": ["a", "b"], "answer": 1},
    {"type": "truefalse", "topic": "ب", "question": "q2", "answer": true},
    {"type": "matching", "topic": "ب", "question": "q3", "pairs": [["1", "x"], ["2", "y"]]}
  ]
}
''';

void main() {
  test('فایل درست خونده می‌شه', () {
    final parsed = ExamParser.parse(_valid);
    expect(parsed.title, 'تست');
    expect(parsed.questions.length, 3);
    expect(parsed.questions[0].type, QType.mcq);
    expect(parsed.questions[0].answerIndex, 1);
    expect(parsed.questions[2].pairs.length, 2);
  });

  test('JSON داخل ```json هم خونده می‌شه', () {
    final parsed = ExamParser.parse('```json\n$_valid\n```');
    expect(parsed.questions.length, 3);
  });

  test('اندیس جواب خارج از محدوده خطا می‌ده', () {
    const bad =
        '{"questions":[{"type":"mcq","question":"q","options":["a","b"],"answer":2}]}';
    expect(() => ExamParser.parse(bad), throwsFormatException);
  });

  test('تاریخ میلادی به شمسی درست تبدیل می‌شه', () {
    expect(JalaliDate.fromDateTime(DateTime(2026, 3, 21)).format(), '1405/01/01');
    expect(JalaliDate.fromDateTime(DateTime(2026, 12, 11)).format(), '1405/09/20');
  });

  test('تاریخ شمسی به میلادی درست تبدیل می‌شه', () {
    expect(JalaliDate.toGregorian(1405, 9, 20), DateTime(2026, 12, 11));
    expect(JalaliDate.toGregorian(1405, 1, 1), DateTime(2026, 3, 21));
  });

  test('سال کبیسه و تعداد روزهای ماه', () {
    expect(JalaliDate.isLeap(1403), true);
    expect(JalaliDate.isLeap(1404), false);
    expect(JalaliDate.daysInMonth(1403, 12), 30);
    expect(JalaliDate.daysInMonth(1404, 12), 29);
    expect(JalaliDate.daysInMonth(1405, 7), 30);
    expect(JalaliDate.daysInMonth(1405, 3), 31);
  });

  test('رفت و برگشت تبدیل تاریخ برای چند سال', () {
    var d = DateTime(2024, 1, 1);
    while (d.year < 2030) {
      final j = JalaliDate.fromDateTime(d);
      expect(JalaliDate.toGregorian(j.year, j.month, j.day), d);
      d = d.add(const Duration(days: 1));
    }
  });
}
