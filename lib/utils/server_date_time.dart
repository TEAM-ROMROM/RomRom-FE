// 서버 시각 해석 단일 지점: 서버 LocalDateTime 은 시간대 표기 없는 KST (운영 컨테이너 TZ=Asia/Seoul)
import 'package:intl/intl.dart';
import 'package:json_annotation/json_annotation.dart';

// KST 는 서머타임 없는 UTC+9
const Duration _serverUtcOffset = Duration(hours: 9);
final RegExp _explicitZonePattern = RegExp(r'(Z|[+-]\d{2}:?\d{2})$');

/// 서버 시각 값 > 기기 로컬 시각: ISO 문자열 · 배열 [년,월,일,시,분,초] · epoch ms (해석 불가 > null)
DateTime? parseServerDateTime(Object? value) {
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is List && value.length >= 3 && value.every((part) => part is int)) {
    final parts = value.cast<int>();
    int partAt(int index) => index < parts.length ? parts[index] : 0;
    return _fromServerWallClock(DateTime.utc(parts[0], parts[1], parts[2], partAt(3), partAt(4), partAt(5)));
  }
  if (value is! String) return null;
  // 시간대 표기가 있으면 그대로 (앱이 toJson 으로 만든 UTC 값 포함)
  if (_explicitZonePattern.hasMatch(value)) return DateTime.tryParse(value)?.toLocal();
  final wallClock = DateTime.tryParse('${value}Z');
  return wallClock == null ? null : _fromServerWallClock(wallClock);
}

/// 기기 로컬 시각 > 서버 LocalDateTime 문자열 "2026-11-06T15:00:00" (KST)
String formatServerLocalDateTime(DateTime dateTime) {
  return DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(dateTime.toUtc().add(_serverUtcOffset));
}

DateTime _fromServerWallClock(DateTime wallClockAsUtc) => wallClockAsUtc.subtract(_serverUtcOffset).toLocal();

/// 모델 DateTime 필드 변환: 읽기 > 서버 시각 해석, 쓰기 > UTC 표기 (다시 읽어도 같은 시각)
class ServerDateTimeConverter implements JsonConverter<DateTime, String> {
  const ServerDateTimeConverter();

  @override
  DateTime fromJson(String json) => parseServerDateTime(json) ?? (throw FormatException('server date time', json));

  @override
  String toJson(DateTime object) => object.toUtc().toIso8601String();
}
