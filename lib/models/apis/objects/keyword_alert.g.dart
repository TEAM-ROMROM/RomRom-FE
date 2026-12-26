// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'keyword_alert.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KeywordAlert _$KeywordAlertFromJson(Map<String, dynamic> json) => KeywordAlert(
  keywordAlertId: json['keywordAlertId'] as String?,
  keyword: json['keyword'] as String?,
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
);

Map<String, dynamic> _$KeywordAlertToJson(KeywordAlert instance) => <String, dynamic>{
  'keywordAlertId': instance.keywordAlertId,
  'keyword': instance.keyword,
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
