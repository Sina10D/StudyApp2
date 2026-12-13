// پنجره‌ی انتخاب تاریخ شمسی: روز، ماه و سال با سه منوی کشویی.

import 'package:flutter/material.dart';

import '../jalali.dart';

/// تاریخ انتخاب‌شده رو به صورت DateTime میلادی برمی‌گردونه (یا null اگه انصراف بده)
Future<DateTime?> pickJalaliDate(BuildContext context, {DateTime? initial}) {
  final start = JalaliDate.fromDateTime(initial ?? DateTime.now());
  var y = start.year;
  var m = start.month;
  var d = start.day;

  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final maxDay = JalaliDate.daysInMonth(y, m);
        if (d > maxDay) d = maxDay;
        return AlertDialog(
          title: const Text('انتخاب تاریخ'),
          content: Row(
            children: [
              Expanded(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: d,
                  items: [
                    for (var i = 1; i <= maxDay; i++)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => d = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: m,
                  items: [
                    for (var i = 1; i <= 12; i++)
                      DropdownMenuItem(
                          value: i, child: Text(jalaliMonthNames[i - 1])),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => m = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: y,
                  items: [
                    for (var i = start.year - 1; i <= start.year + 6; i++)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => y = v);
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, JalaliDate.toGregorian(y, m, d)),
              child: const Text('تأیید'),
            ),
          ],
        );
      },
    ),
  );
}
