// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_history_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationHistoryRequest _$NotificationHistoryRequestFromJson(Map<String, dynamic> json) =>
    NotificationHistoryRequest(
      notificationHistoryId: json['notificationHistoryId'] as String?,
      notificationType: json['notificationType'] as String?,
      title: json['title'] as String?,
      body: json['body'] as String?,
      payload: json['payload'] as Map<String, dynamic>?,
      publishedAt: _$JsonConverterFromJson<String, DateTime>(
        json['publishedAt'],
        const ServerDateTimeConverter().fromJson,
      ),
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 0,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 10,
    );

Map<String, dynamic> _$NotificationHistoryRequestToJson(NotificationHistoryRequest instance) => <String, dynamic>{
  'notificationHistoryId': instance.notificationHistoryId,
  'notificationType': instance.notificationType,
  'title': instance.title,
  'body': instance.body,
  'payload': instance.payload,
  'publishedAt': _$JsonConverterToJson<String, DateTime>(instance.publishedAt, const ServerDateTimeConverter().toJson),
  'pageNumber': instance.pageNumber,
  'pageSize': instance.pageSize,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
