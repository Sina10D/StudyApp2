// مدل‌های داده‌ی اپ: درس، سؤال، مجموعه‌ی آزمون و نتیجه‌ی آزمون.
//
// هر مدل دو تابع داره:
//   toJson   : تبدیل به Map برای ذخیره روی دستگاه
//   fromJson : ساخت دوباره‌ی مدل از Map

/// انواع سؤال‌هایی که اپ می‌شناسه.
/// اسم هر مورد (mcq, truefalse, matching) همون مقداریه که تو فایل سؤال‌ها نوشته می‌شه.
enum QType { mcq, truefalse, matching }

/// یک درس دانشگاهی
class Course {
  final String id;
  final String name;
  final int units;

  const Course({required this.id, required this.name, required this.units});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'units': units};

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as String,
        name: j['name'] as String,
        units: j['units'] as int,
      );
}

/// یک سؤال. فیلدهایی که به نوع سؤال مربوط نیستن مقدار پیش‌فرض دارن.
class Question {
  final QType type;
  final String topic; // مبحث سؤال، برای پیدا کردن نقاط ضعف
  final String text;
  final String explanation; // توضیح جواب، بعد از آزمون نشون داده می‌شه
  final List<String> options; // فقط mcq
  final int answerIndex; // فقط mcq - از صفر شروع می‌شه
  final bool answerBool; // فقط truefalse
  final List<List<String>> pairs; // فقط matching - هر عضو [چپ, راست]

  const Question({
    required this.type,
    required this.topic,
    required this.text,
    this.explanation = '',
    this.options = const [],
    this.answerIndex = 0,
    this.answerBool = false,
    this.pairs = const [],
  });

  /// ساخت سؤال از یک Map (هم برای فایل ورودی هم برای داده‌ی ذخیره‌شده).
  /// اگه چیزی اشتباه باشه، FormatException با پیام فارسی و شماره‌ی سؤال می‌ده.
  factory Question.fromJson(Map<String, dynamic> j, int number) {
    FormatException fail(String msg) =>
        FormatException('سؤال شماره $number: $msg');

    final text = (j['question'] ?? '').toString().trim();
    if (text.isEmpty) throw fail('فیلد question خالیه.');
    final topic = (j['topic'] ?? 'عمومی').toString().trim();
    final explanation = (j['explanation'] ?? '').toString().trim();
    final type = (j['type'] ?? '').toString().trim();

    if (type == 'mcq') {
      final raw = j['options'];
      if (raw is! List || raw.length < 2) {
        throw fail('برای mcq فیلد options باید لیستی با حداقل ۲ گزینه باشه.');
      }
      final options = raw.map((e) => e.toString()).toList();
      final answer = j['answer'];
      if (answer is! int || answer < 0 || answer >= options.length) {
        throw fail(
            'فیلد answer باید شماره‌ی گزینه‌ی درست باشه و از صفر شروع بشه (بین 0 و ${options.length - 1}).');
      }
      return Question(
        type: QType.mcq,
        topic: topic,
        text: text,
        explanation: explanation,
        options: options,
        answerIndex: answer,
      );
    }

    if (type == 'truefalse') {
      final answer = j['answer'];
      if (answer is! bool) {
        throw fail('برای truefalse فیلد answer باید true یا false باشه.');
      }
      return Question(
        type: QType.truefalse,
        topic: topic,
        text: text,
        explanation: explanation,
        answerBool: answer,
      );
    }

    if (type == 'matching') {
      final raw = j['pairs'];
      if (raw is! List || raw.length < 2) {
        throw fail('برای matching فیلد pairs باید لیستی با حداقل ۲ جفت باشه.');
      }
      final pairs = <List<String>>[];
      for (final p in raw) {
        if (p is! List || p.length != 2) {
          throw fail('هر عضو pairs باید دقیقاً دو مقدار داشته باشه: [چپ, راست].');
        }
        pairs.add([p[0].toString(), p[1].toString()]);
      }
      return Question(
        type: QType.matching,
        topic: topic,
        text: text,
        explanation: explanation,
        pairs: pairs,
      );
    }

    throw fail(
        'فیلد type باید یکی از mcq ، truefalse یا matching باشه (الان: "$type").');
  }

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{
      'type': type.name,
      'topic': topic,
      'question': text,
      'explanation': explanation,
    };
    switch (type) {
      case QType.mcq:
        m['options'] = options;
        m['answer'] = answerIndex;
      case QType.truefalse:
        m['answer'] = answerBool;
      case QType.matching:
        m['pairs'] = pairs;
    }
    return m;
  }
}

/// یک مجموعه سؤال که از فایل وارد شده و به یک درس وصله
class ExamSet {
  final String id;
  final String courseId;
  final String title;
  final List<Question> questions;

  const ExamSet({
    required this.id,
    required this.courseId,
    required this.title,
    required this.questions,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'questions': questions.map((q) => q.toJson()).toList(),
      };

  factory ExamSet.fromJson(Map<String, dynamic> j) {
    final raw = j['questions'] as List;
    return ExamSet(
      id: j['id'] as String,
      courseId: j['courseId'] as String,
      title: j['title'] as String,
      questions: [
        for (var i = 0; i < raw.length; i++)
          Question.fromJson(raw[i] as Map<String, dynamic>, i + 1),
      ],
    );
  }
}

/// نتیجه‌ی یک بار آزمون دادن
class ExamResult {
  final String id;
  final String courseId;
  final String examTitle;
  final DateTime date;
  final double percent; // بین ۰ تا ۱۰۰
  final double earned; // مجموع امتیاز کسب‌شده
  final double total; // تعداد کل سؤال‌ها
  // برای هر مبحث: [امتیاز کسب‌شده, تعداد سؤال]
  final Map<String, List<double>> topics;
  // 'exam' = آزمون تایمردار ، 'practice' = تمرین با جواب فوری
  final String mode;

  const ExamResult({
    required this.id,
    required this.courseId,
    required this.examTitle,
    required this.date,
    required this.percent,
    required this.earned,
    required this.total,
    required this.topics,
    this.mode = 'exam',
  });

  /// فقط آزمون‌های تایمردار تو نمودارها و معدل حساب می‌شن
  bool get isTimed => mode == 'exam';

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'examTitle': examTitle,
        'date': date.toIso8601String(),
        'percent': percent,
        'earned': earned,
        'total': total,
        'topics': topics,
        'mode': mode,
      };

  factory ExamResult.fromJson(Map<String, dynamic> j) {
    final topics = <String, List<double>>{};
    (j['topics'] as Map<String, dynamic>).forEach((k, v) {
      topics[k] = (v as List).map((e) => (e as num).toDouble()).toList();
    });
    return ExamResult(
      id: j['id'] as String,
      courseId: j['courseId'] as String,
      examTitle: j['examTitle'] as String,
      date: DateTime.parse(j['date'] as String),
      percent: (j['percent'] as num).toDouble(),
      earned: (j['earned'] as num).toDouble(),
      total: (j['total'] as num).toDouble(),
      topics: topics,
      mode: (j['mode'] ?? 'exam') as String,
    );
  }
}
