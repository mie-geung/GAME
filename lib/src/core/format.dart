import 'package:intl/intl.dart';

import 'save_store.dart' show maxElapsedMs;

/// 두 값을 잇는 가운뎃점(예: "스도쿠 · 보통").
const String dotSeparator = ' · ';

/// 시간을 "04:48" 꼴로. 1시간 이상은 "1:02:03", 최대 "99:59:59".
String formatClock(int ms) {
  final clamped = ms < 0 ? 0 : (ms > maxElapsedMs ? maxElapsedMs : ms);
  final totalSeconds = clamped ~/ 1000;
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds ~/ 60) % 60;
  final s = totalSeconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  if (h > 0) return '$h:${two(m)}:${two(s)}';
  return '${two(m)}:${two(s)}';
}

/// 숫자를 "12,480" 꼴로.
String formatNumber(int value, String locale) =>
    NumberFormat.decimalPattern(locale).format(value);

/// 설정 화면의 버전 글자. "1.0.0"처럼 끝이 ".0"이면 "1.0"으로 줄인다.
String shortVersion(String version) {
  final core = version.split('+').first.trim();
  final parts = core.split('.');
  if (parts.length == 3 && parts[2] == '0') return '${parts[0]}.${parts[1]}';
  return core;
}
