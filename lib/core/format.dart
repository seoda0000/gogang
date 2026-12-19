import 'package:intl/intl.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 월=1 … 일=7 → '월'
String weekdayShort(DateTime d) => _weekdays[d.weekday - 1];

/// 2026년 12월 19일
String fullDate(DateTime d) => '${d.year}년 ${d.month}월 ${d.day}일';

/// 12월 19일
String monthDay(DateTime d) => '${d.month}월 ${d.day}일';

/// 12월 19일 토요일
String monthDayWeekday(DateTime d) =>
    '${d.month}월 ${d.day}일 ${weekdayShort(d)}요일';

/// 2025년 7월
String yearMonth(DateTime d) => '${d.year}년 ${d.month}월';

/// 2025-07-20
String isoDate(DateTime? d) =>
    d == null ? '' : DateFormat('yyyy-MM-dd').format(d);

/// 오후 2:00
String shortTime(DateTime d) {
  final pm = d.hour >= 12;
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${pm ? '오후' : '오전'} $h:${d.minute.toString().padLeft(2, '0')}';
}

/// 오후 03시 40분
String longTime(DateTime d) {
  final pm = d.hour >= 12;
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${pm ? '오후' : '오전'} ${h.toString().padLeft(2, '0')}시 '
      '${d.minute.toString().padLeft(2, '0')}분';
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 1,000
String thousands(int n) => NumberFormat('#,###').format(n);
