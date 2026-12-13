// حالت کلی اپ (درس‌ها، آزمون‌ها، نتیجه‌ها، کارها، رویدادها، تم) و ذخیره‌ی اون روی دستگاه.
//
// AppState یه ChangeNotifier ـه: هر وقت داده عوض بشه notifyListeners صدا زده می‌شه
// و صفحه‌هایی که با ListenableBuilder به appState گوش می‌دن خودشون دوباره ساخته می‌شن.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'planner_models.dart';

/// یک مبحث ضعیف (برای نمایش تو داشبورد)
class WeakTopic {
  final String courseName;
  final String topic;
  final double percent;

  const WeakTopic(this.courseName, this.topic, this.percent);
}

class AppState extends ChangeNotifier {
  List<Course> courses = [];
  List<ExamSet> exams = [];
  List<ExamResult> results = []; // به ترتیب زمان (قدیمی‌ترین اول)
  List<TaskItem> tasks = [];
  List<EventItem> events = [];
  ThemeMode themeMode = ThemeMode.light;

  static const _key = 'data';
  static const _themeKey = 'theme';

  /// یه شناسه‌ی یکتا بر اساس زمان
  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// خوندن داده‌ها موقع بالا اومدن اپ
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode =
        prefs.getString(_themeKey) == 'dark' ? ThemeMode.dark : ThemeMode.light;

    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      courses = [
        for (final e in (m['courses'] as List? ?? []))
          Course.fromJson(e as Map<String, dynamic>),
      ];
      exams = [
        for (final e in (m['exams'] as List? ?? []))
          ExamSet.fromJson(e as Map<String, dynamic>),
      ];
      results = [
        for (final e in (m['results'] as List? ?? []))
          ExamResult.fromJson(e as Map<String, dynamic>),
      ];
      tasks = [
        for (final e in (m['tasks'] as List? ?? []))
          TaskItem.fromJson(e as Map<String, dynamic>),
      ];
      events = [
        for (final e in (m['events'] as List? ?? []))
          EventItem.fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      // اگه داده خراب بود، یه نسخه‌ی پشتیبان نگه می‌داریم و خالی شروع می‌کنیم
      await prefs.setString('${_key}_backup', raw);
      courses = [];
      exams = [];
      results = [];
      tasks = [];
      events = [];
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'courses': courses.map((c) => c.toJson()).toList(),
      'exams': exams.map((e) => e.toJson()).toList(),
      'results': results.map((r) => r.toJson()).toList(),
      'tasks': tasks.map((t) => t.toJson()).toList(),
      'events': events.map((e) => e.toJson()).toList(),
    };
    await prefs.setString(_key, jsonEncode(data));
  }

  void _changed() {
    _save();
    notifyListeners();
  }

  // ---- تم ----
  Future<void> toggleTheme() async {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _themeKey, themeMode == ThemeMode.dark ? 'dark' : 'light');
  }

  // ---- درس‌ها ----
  Course? courseById(String? id) {
    if (id == null) return null;
    for (final c in courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  void addCourse(String name, int units) {
    courses.add(Course(id: newId(), name: name, units: units));
    _changed();
  }

  void deleteCourse(String id) {
    courses.removeWhere((c) => c.id == id);
    exams.removeWhere((e) => e.courseId == id);
    results.removeWhere((r) => r.courseId == id);
    tasks.removeWhere((t) => t.courseId == id);
    events.removeWhere((e) => e.courseId == id);
    _changed();
  }

  // ---- آزمون‌ها ----
  List<ExamSet> examsOf(String courseId) =>
      exams.where((e) => e.courseId == courseId).toList();

  void addExam(ExamSet exam) {
    exams.add(exam);
    _changed();
  }

  void deleteExam(String id) {
    exams.removeWhere((e) => e.id == id);
    _changed();
  }

  // ---- نتیجه‌ها ----
  List<ExamResult> resultsOf(String courseId) =>
      results.where((r) => r.courseId == courseId).toList();

  /// فقط آزمون‌های تایمردار (تمرین‌ها تو نمودار و معدل حساب نمی‌شن)
  List<ExamResult> timedResultsOf(String courseId) =>
      results.where((r) => r.courseId == courseId && r.isTimed).toList();

  void addResult(ExamResult r) {
    results.add(r);
    _changed();
  }

  // ---- نمره‌ها و معدل (فقط آزمون‌های تایمردار داخل اپ) ----

  /// میانگین درصد آزمون‌های یک درس، یا null اگه آزمونی نداده باشی
  double? courseAverage(String courseId) {
    final list = timedResultsOf(courseId);
    if (list.isEmpty) return null;
    return list.map((r) => r.percent).reduce((a, b) => a + b) / list.length;
  }

  /// معدل وزنی از ۲۰ (وزن هر درس = تعداد واحدش)
  double? weightedAverage20() {
    var sum = 0.0;
    var units = 0;
    for (final c in courses) {
      final avg = courseAverage(c.id);
      if (avg == null) continue;
      sum += (avg / 5) * c.units;
      units += c.units;
    }
    return units == 0 ? null : sum / units;
  }

  // ---- مبحث‌ها ----

  /// اسم مبحث‌هایی که تو آزمون‌های تایمردار این درس بوده
  List<String> topicsOf(String courseId) {
    final set = <String>{};
    for (final r in timedResultsOf(courseId)) {
      set.addAll(r.topics.keys);
    }
    return set.toList()..sort();
  }

  /// درصد یک مبحث تو هر آزمون تایمردار، به ترتیب زمان
  List<double> topicSeries(String courseId, String topic) {
    final out = <double>[];
    for (final r in timedResultsOf(courseId)) {
      final v = r.topics[topic];
      if (v != null && v[1] > 0) out.add(v[0] / v[1] * 100);
    }
    return out;
  }

  /// ضعیف‌ترین مبحث‌ها از روی همه‌ی آزمون‌های تایمردار
  List<WeakTopic> weakTopics({int limit = 3, double below = 60}) {
    final sums = <String, List<double>>{}; // کلید: courseId||topic
    for (final r in results.where((r) => r.isTimed)) {
      r.topics.forEach((topic, v) {
        final s = sums.putIfAbsent('${r.courseId}||$topic', () => [0.0, 0.0]);
        s[0] += v[0];
        s[1] += v[1];
      });
    }
    final list = <WeakTopic>[];
    sums.forEach((key, s) {
      if (s[1] == 0) return;
      final percent = s[0] / s[1] * 100;
      if (percent >= below) return;
      final parts = key.split('||');
      final course = courseById(parts[0]);
      if (course == null) return;
      list.add(WeakTopic(course.name, parts.sublist(1).join('||'), percent));
    });
    list.sort((a, b) => a.percent.compareTo(b.percent));
    return list.take(limit).toList();
  }

  // ---- کارهای روزانه ----
  void addTask(TaskItem t) {
    tasks.add(t);
    _changed();
  }

  void toggleTask(String id) {
    final i = tasks.indexWhere((t) => t.id == id);
    if (i < 0) return;
    tasks[i].done = !tasks[i].done;
    _changed();
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _changed();
  }

  // ---- رویدادها ----
  void addEvent(EventItem e) {
    events.add(e);
    _changed();
  }

  void deleteEvent(String id) {
    events.removeWhere((e) => e.id == id);
    _changed();
  }
}

/// تنها نمونه‌ی حالت اپ؛ همه‌ی صفحه‌ها از همین استفاده می‌کنن.
final appState = AppState();
