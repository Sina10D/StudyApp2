// خوندن فایل سؤال‌ها (JSON) و تبدیلش به سؤال‌های اپ.
//
// فرمت فایل تو README و PROMPT_FOR_AI.txt توضیح داده شده.

import 'dart:convert';

import 'models.dart';

class ParsedExam {
  final String title;
  final String? course; // اسم درس داخل فایل، اگه نوشته شده باشه
  final List<Question> questions;

  const ParsedExam({
    required this.title,
    required this.course,
    required this.questions,
  });
}

class ExamParser {
  /// jsonDecode با پیام خطای فارسی
  static Object? _decode(String t) {
    try {
      return jsonDecode(t);
    } on FormatException catch (e) {
      throw FormatException('فایل یه JSON معتبر نیست: ${e.message}');
    }
  }

  /// متن فایل رو می‌گیره و ParsedExam برمی‌گردونه.
  /// اگه مشکلی تو فایل باشه، FormatException با پیام فارسی پرتاب می‌کنه.
  static ParsedExam parse(String text) {
    var t = text.trim();

    // بعضی فایل‌ها با کاراکتر نامرئی BOM شروع می‌شن
    if (t.startsWith('\uFEFF')) t = t.substring(1);

    // هوش مصنوعی‌ها گاهی JSON رو داخل ```json ... ``` می‌ذارن؛ اون‌ها رو برمی‌داریم
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      t = t.replaceFirst(RegExp(r'```\s*$'), '');
      t = t.trim();
    }

    final Object? data = _decode(t);

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
          'ساختار فایل درست نیست: باید با { شروع بشه و فیلد questions داشته باشه.');
    }

    final rawQuestions = data['questions'];
    if (rawQuestions is! List || rawQuestions.isEmpty) {
      throw const FormatException(
          'فیلد questions پیدا نشد یا خالیه.');
    }

    final questions = <Question>[];
    for (var i = 0; i < rawQuestions.length; i++) {
      final q = rawQuestions[i];
      if (q is! Map<String, dynamic>) {
        throw FormatException('سؤال شماره ${i + 1}: ساختار درست نیست.');
      }
      questions.add(Question.fromJson(q, i + 1));
    }

    final title = (data['title'] ?? '').toString().trim();
    final course = (data['course'] ?? '').toString().trim();

    return ParsedExam(
      title: title.isEmpty ? 'آزمون بدون عنوان' : title,
      course: course.isEmpty ? null : course,
      questions: questions,
    );
  }
}
