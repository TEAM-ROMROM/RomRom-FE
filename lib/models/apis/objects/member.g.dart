// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Member _$MemberFromJson(Map<String, dynamic> json) => Member(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  memberId: json['memberId'] as String?,
  email: json['email'] as String?,
  nickname: json['nickname'] as String?,
  socialPlatform: json['socialPlatform'] as String?,
  profileUrl: json['profileUrl'] as String?,
  role: json['role'] as String?,
  accountStatus: json['accountStatus'] as String?,
  lastActiveAt: _$JsonConverterFromJson<String, DateTime>(
    json['lastActiveAt'],
    const ServerDateTimeConverter().fromJson,
  ),
  isFirstLogin: json['isFirstLogin'] as bool?,
  isItemCategorySaved: json['isItemCategorySaved'] as bool?,
  isFirstItemPosted: json['isFirstItemPosted'] as bool?,
  isMemberLocationSaved: json['isMemberLocationSaved'] as bool?,
  isRequiredTermsAgreed: json['isRequiredTermsAgreed'] as bool?,
  isMarketingInfoAgreed: json['isMarketingInfoAgreed'] as bool?,
  isActivityNotificationAgreed: json['isActivityNotificationAgreed'] as bool?,
  isChatNotificationAgreed: json['isChatNotificationAgreed'] as bool?,
  isContentNotificationAgreed: json['isContentNotificationAgreed'] as bool?,
  isTradeNotificationAgreed: json['isTradeNotificationAgreed'] as bool?,
  isDoNotDisturbEnabled: json['isDoNotDisturbEnabled'] as bool?,
  doNotDisturbStartTime: json['doNotDisturbStartTime'] as String?,
  doNotDisturbEndTime: json['doNotDisturbEndTime'] as String?,
  latitude: (json['latitude'] as num?)?.toDouble(),
  longitude: (json['longitude'] as num?)?.toDouble(),
  totalLikeCount: (json['totalLikeCount'] as num?)?.toInt(),
  searchRadiusInMeters: (json['searchRadiusInMeters'] as num?)?.toDouble(),
  isBlocked: json['isBlocked'] as bool?,
  locationAddress: json['locationAddress'] as String?,
  isOnline: json['isOnline'] as bool?,
);

Map<String, dynamic> _$MemberToJson(Member instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'memberId': instance.memberId,
  'email': instance.email,
  'nickname': instance.nickname,
  'socialPlatform': instance.socialPlatform,
  'profileUrl': instance.profileUrl,
  'role': instance.role,
  'accountStatus': instance.accountStatus,
  'lastActiveAt': _$JsonConverterToJson<String, DateTime>(
    instance.lastActiveAt,
    const ServerDateTimeConverter().toJson,
  ),
  'isFirstLogin': instance.isFirstLogin,
  'isItemCategorySaved': instance.isItemCategorySaved,
  'isFirstItemPosted': instance.isFirstItemPosted,
  'isMemberLocationSaved': instance.isMemberLocationSaved,
  'isRequiredTermsAgreed': instance.isRequiredTermsAgreed,
  'isMarketingInfoAgreed': instance.isMarketingInfoAgreed,
  'isActivityNotificationAgreed': instance.isActivityNotificationAgreed,
  'isChatNotificationAgreed': instance.isChatNotificationAgreed,
  'isContentNotificationAgreed': instance.isContentNotificationAgreed,
  'isTradeNotificationAgreed': instance.isTradeNotificationAgreed,
  'isDoNotDisturbEnabled': instance.isDoNotDisturbEnabled,
  'doNotDisturbStartTime': instance.doNotDisturbStartTime,
  'doNotDisturbEndTime': instance.doNotDisturbEndTime,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'totalLikeCount': instance.totalLikeCount,
  'searchRadiusInMeters': instance.searchRadiusInMeters,
  'isOnline': instance.isOnline,
  'isBlocked': instance.isBlocked,
  'locationAddress': instance.locationAddress,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
