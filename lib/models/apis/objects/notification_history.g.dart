// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_history.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationHistory _$NotificationHistoryFromJson(Map<String, dynamic> json) => NotificationHistory(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  notificationHistoryId: json['notificationHistoryId'] as String?,
  member: json['member'] == null ? null : Member.fromJson(json['member'] as Map<String, dynamic>),
  notificationType: json['notificationType'] as String?,
  title: json['title'] as String?,
  body: json['body'] as String?,
  payload: json['payload'] as Map<String, dynamic>?,
  isRead: json['isRead'] as bool?,
  publishedAt: _$JsonConverterFromJson<String, DateTime>(json['publishedAt'], const ServerDateTimeConverter().fromJson),
);

Map<String, dynamic> _$NotificationHistoryToJson(NotificationHistory instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'notificationHistoryId': instance.notificationHistoryId,
  'member': instance.member?.toJson(),
  'notificationType': instance.notificationType,
  'title': instance.title,
  'body': instance.body,
  'payload': instance.payload,
  'isRead': instance.isRead,
  'publishedAt': _$JsonConverterToJson<String, DateTime>(instance.publishedAt, const ServerDateTimeConverter().toJson),
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
