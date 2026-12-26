// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_appointment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatAppointment _$ChatAppointmentFromJson(Map<String, dynamic> json) => ChatAppointment(
  appointmentAt: _$JsonConverterFromJson<String, DateTime>(
    json['appointmentAt'],
    const ServerDateTimeConverter().fromJson,
  ),
  placeName: json['placeName'] as String?,
  latitude: (json['latitude'] as num?)?.toDouble(),
  longitude: (json['longitude'] as num?)?.toDouble(),
  status: $enumDecodeNullable(
    _$ChatAppointmentStatusEnumMap,
    json['status'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  statusChangedMemberId: json['statusChangedMemberId'] as String?,
);

Map<String, dynamic> _$ChatAppointmentToJson(ChatAppointment instance) => <String, dynamic>{
  'appointmentAt': _$JsonConverterToJson<String, DateTime>(
    instance.appointmentAt,
    const ServerDateTimeConverter().toJson,
  ),
  'placeName': instance.placeName,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'status': _$ChatAppointmentStatusEnumMap[instance.status],
  'statusChangedMemberId': instance.statusChangedMemberId,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

const _$ChatAppointmentStatusEnumMap = {
  ChatAppointmentStatus.proposed: 'PROPOSED',
  ChatAppointmentStatus.accepted: 'ACCEPTED',
  ChatAppointmentStatus.canceled: 'CANCELED',
};

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
