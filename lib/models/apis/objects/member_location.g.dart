// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_location.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberLocation _$MemberLocationFromJson(Map<String, dynamic> json) => MemberLocation(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  memberLocationId: json['memberLocationId'] as String?,
  member: json['member'] as String?,
  longitude: (json['longitude'] as num?)?.toDouble(),
  latitude: (json['latitude'] as num?)?.toDouble(),
  siDo: json['siDo'] as String?,
  siGunGu: json['siGunGu'] as String?,
  eupMyoenDong: json['eupMyoenDong'] as String?,
  ri: json['ri'] as String?,
  isLocationVerified: json['isLocationVerified'] as bool?,
  locationVerifiedAt: _$JsonConverterFromJson<String, DateTime>(
    json['locationVerifiedAt'],
    const ServerDateTimeConverter().fromJson,
  ),
  locationVerificationMethod: json['locationVerificationMethod'] as String?,
);

Map<String, dynamic> _$MemberLocationToJson(MemberLocation instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'memberLocationId': instance.memberLocationId,
  'member': instance.member,
  'longitude': instance.longitude,
  'latitude': instance.latitude,
  'siDo': instance.siDo,
  'siGunGu': instance.siGunGu,
  'eupMyoenDong': instance.eupMyoenDong,
  'ri': instance.ri,
  'isLocationVerified': instance.isLocationVerified,
  'locationVerifiedAt': _$JsonConverterToJson<String, DateTime>(
    instance.locationVerifiedAt,
    const ServerDateTimeConverter().toJson,
  ),
  'locationVerificationMethod': instance.locationVerificationMethod,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
