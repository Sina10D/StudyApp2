// مدل‌های برنامه‌ریزی: کار روزانه و رویداد (امتحان، کوییز، تمرین، کلاس هفتگی).

/// نوع رویداد
enum EventType { midterm, finalExam, quiz, assignment, classWeekly }

extension EventTypeInfo on EventType {
  String get label => switch (this) {
        EventType.midterm => 'میان‌ترم',
        EventType.finalExam => 'پایان‌ترم',
        EventType.quiz => 'کوییز',
        EventType.assignment => 'تحویل تمرین یا پروژه',
        EventType.classWeekly => 'کلاس هفتگی',
      };

  /// امتحان‌های اصلی که یادآوری دارن
  bool get isMainExam => this == EventType.midterm || this == EventType.finalExam;
}

/// یک کار روزانه
class TaskItem {
  final String id;
  final String title;
  final String? courseId; // درس مربوطه (می‌تونه خالی باشه)
  final int priority; // 0 کم، 1 متوسط، 2 زیاد
  final String note;
  bool done;
  final DateTime createdAt;

  TaskItem({
    required this.id,
    required this.title,
    this.courseId,
    this.priority = 1,
    this.note = '',
    this.done = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'courseId': courseId,
        'priority': priority,
        'note': note,
        'done': done,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
        id: j['id'] as String,
        title: j['title'] as String,
        courseId: j['courseId'] as String?,
        priority: (j['priority'] ?? 1) as int,
        note: (j['note'] ?? '') as String,
        done: (j['done'] ?? false) as bool,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// یک رویداد. دو شکل داره:
///  - تاریخ‌دار (امتحان، کوییز، تحویل تمرین): فیلد date پره
///  - کلاس هفتگی: فیلد weekday پره
class EventItem {
  final String id;
  final EventType type;
  final String title;
  final String? courseId;
  final DateTime? date; // فقط تاریخ (ساعتش صفره)
  final int? weekday; // 1 = دوشنبه ... 7 = یکشنبه (فقط کلاس هفتگی)
  final int? startMinutes; // ساعت شروع، به دقیقه از نیمه‌شب
  final int? endMinutes; // ساعت پایان (فقط کلاس هفتگی)

  const EventItem({
    required this.id,
    required this.type,
    required this.title,
    this.courseId,
    this.date,
    this.weekday,
    this.startMinutes,
    this.endMinutes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'courseId': courseId,
        'date': date?.toIso8601String(),
        'weekday': weekday,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
      };

  factory EventItem.fromJson(Map<String, dynamic> j) => EventItem(
        id: j['id'] as String,
        type: EventType.values.byName(j['type'] as String),
        title: j['title'] as String,
        courseId: j['courseId'] as String?,
        date: j['date'] == null ? null : DateTime.parse(j['date'] as String),
        weekday: j['weekday'] as int?,
        startMinutes: j['startMinutes'] as int?,
        endMinutes: j['endMinutes'] as int?,
      );
}
