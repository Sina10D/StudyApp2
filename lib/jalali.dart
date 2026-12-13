// ابزارهای تاریخ شمسی، اسم ماه و روزهای هفته، و تبدیل ارقام فارسی.

const jalaliMonthNames = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

/// اسم روز هفته. کلید همون DateTime.weekday ـه: دوشنبه = 1 ... یکشنبه = 7
const weekdayNames = {
  1: 'دوشنبه',
  2: 'سه‌شنبه',
  3: 'چهارشنبه',
  4: 'پنجشنبه',
  5: 'جمعه',
  6: 'شنبه',
  7: 'یکشنبه',
};

/// ترتیب روزهای هفته تو ایران (از شنبه شروع می‌شه)
const persianWeekOrder = [6, 7, 1, 2, 3, 4, 5];

/// تاریخ شمسی. با الگوریتم معروف تبدیل میلادی و جلالی ساخته شده.
class JalaliDate {
  final int year;
  final int month;
  final int day;

  const JalaliDate(this.year, this.month, this.day);

  /// میلادی ← شمسی
  factory JalaliDate.fromDateTime(DateTime d) {
    // تعداد روزهای گذشته از اول سال میلادی تا اول هر ماه
    const gDm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    final gy = d.year;
    final gm = d.month;
    final gd = d.day;

    final gy2 = gm > 2 ? gy + 1 : gy;
    var days = 355666 +
        (365 * gy) +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) +
        gd +
        gDm[gm - 1];

    var jy = -1595 + (33 * (days ~/ 12053));
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }

    final int jm;
    final int jd;
    if (days < 186) {
      jm = 1 + days ~/ 31;
      jd = 1 + days % 31;
    } else {
      jm = 7 + (days - 186) ~/ 30;
      jd = 1 + (days - 186) % 30;
    }
    return JalaliDate(jy, jm, jd);
  }

  /// شمسی ← میلادی
  static DateTime toGregorian(int jalaliYear, int jm, int jd) {
    final jy = jalaliYear + 1595;
    var days = -355668 +
        (365 * jy) +
        ((jy ~/ 33) * 8) +
        (((jy % 33) + 3) ~/ 4) +
        jd +
        (jm < 7 ? (jm - 1) * 31 : ((jm - 7) * 30) + 186);

    var gy = 400 * (days ~/ 146097);
    days %= 146097;
    if (days > 36524) {
      days -= 1;
      gy += 100 * (days ~/ 36524);
      days %= 36524;
      if (days >= 365) days += 1;
    }
    gy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      gy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }

    var gd = days + 1;
    final leap = (gy % 4 == 0 && gy % 100 != 0) || gy % 400 == 0;
    final monthLengths = [0, 31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    var gm = 0;
    while (gm < 13 && gd > monthLengths[gm]) {
      gd -= monthLengths[gm];
      gm++;
    }
    return DateTime(gy, gm, gd);
  }

  /// آیا این سال شمسی کبیسه‌ست؟ (اسفند ۳۰ روز داره)
  static bool isLeap(int jy) {
    final back = JalaliDate.fromDateTime(toGregorian(jy, 12, 30));
    return back.month == 12 && back.day == 30;
  }

  /// تعداد روزهای یک ماه شمسی
  static int daysInMonth(int jy, int jm) {
    if (jm <= 6) return 31;
    if (jm <= 11) return 30;
    return isLeap(jy) ? 30 : 29;
  }

  /// مثلاً 1405/09/20
  String format() =>
      '$year/${month.toString().padLeft(2, '0')}/${day.toString().padLeft(2, '0')}';

  /// مثلاً 20 آذر 1405
  String formatLong() => '$day ${jalaliMonthNames[month - 1]} $year';
}

/// «امروز»، «فردا» یا «N روز دیگه» (برای روزهای گذشته «N روز پیش»)
String daysLeftText(int n) {
  if (n == 0) return 'امروز';
  if (n == 1) return 'فردا';
  if (n > 1) return '$n روز دیگه';
  return '${-n} روز پیش';
}

/// دقیقه از نیمه‌شب را به ساعت تبدیل می‌کنه. مثلاً 495 ← 08:15
String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// ارقام فارسی و عربی رو به انگلیسی تبدیل می‌کنه تا int.tryParse کار کنه.
String normalizeDigits(String s) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var out = s;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
  }
  return out;
}
