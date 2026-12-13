// صفحه‌ی نتیجه: نمره، عملکرد در هر مبحث، نقاط ضعف و مرور سؤال‌های اشتباه.

import 'package:flutter/material.dart';

import '../exam_session.dart';
import '../models.dart';

/// درصد یک مبحث از روی [امتیاز, تعداد]
double _pct(List<double> v) => v[1] == 0 ? 0.0 : v[0] / v[1] * 100;

class ResultScreen extends StatelessWidget {
  final ExamResult result;
  final List<QuestionAttempt> attempts;

  const ResultScreen({super.key, required this.result, required this.attempts});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // مبحث‌ها از ضعیف‌ترین به قوی‌ترین
    final topics = result.topics.entries.toList()
      ..sort((a, b) => _pct(a.value).compareTo(_pct(b.value)));
    final weak = topics.where((e) => _pct(e.value) < 60).toList();
    final wrong = attempts.where((a) => a.score() < 1).toList();
    final outOf20 = (result.percent / 5).toStringAsFixed(2);

    return Scaffold(
      appBar: AppBar(title: Text(result.examTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (result.mode == 'practice')
            Card(
              color: theme.colorScheme.tertiaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                    'این یک تمرین بود؛ تو نمودارها و معدل حساب نمی‌شه.'),
              ),
            ),
          // ---- نمره ----
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('${result.percent.toStringAsFixed(1)}٪',
                      style: theme.textTheme.displaySmall),
                  const SizedBox(height: 4),
                  Text('نمره: $outOf20 از ۲۰'),
                  Text(
                      '${result.earned.toStringAsFixed(1)} از ${result.total.round()} سؤال'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ---- نقاط ضعف ----
          Text('نقاط ضعف', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (weak.isEmpty)
            const Text('مبحثی زیر ۶۰٪ نداشتی.')
          else
            for (final e in weak)
              Text('• ${e.key} (${_pct(e.value).round()}٪)'),
          const SizedBox(height: 16),

          // ---- همه‌ی مبحث‌ها ----
          Text('عملکرد در هر مبحث', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final e in topics)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(flex: 3, child: Text(e.key)),
                  Expanded(
                    flex: 3,
                    child: LinearProgressIndicator(value: _pct(e.value) / 100),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text('${_pct(e.value).round()}٪',
                        textAlign: TextAlign.end),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // ---- مرور اشتباه‌ها ----
          if (wrong.isNotEmpty) ...[
            Text('سؤال‌هایی که کامل درست نبودن',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final a in wrong)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.question.text, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text('جواب تو:', style: theme.textTheme.labelMedium),
                      Text(a.yourAnswerText()),
                      const SizedBox(height: 8),
                      Text('جواب درست:', style: theme.textTheme.labelMedium),
                      Text(a.correctAnswerText()),
                      if (a.question.explanation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('توضیح:', style: theme.textTheme.labelMedium),
                        Text(a.question.explanation),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
