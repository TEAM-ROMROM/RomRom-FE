// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_user_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatUserState _$ChatUserStateFromJson(Map<String, dynamic> json) => ChatUserState(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  chatUserStateId: json['chatUserStateId'] as String?,
  chatRoomId: json['chatRoomId'] as String?,
  memberId: json['memberId'] as String?,
  leftAt: _$JsonConverterFromJson<String, DateTime>(json['leftAt'], const ServerDateTimeConverter().fromJson),
  removedAt: _$JsonConverterFromJson<String, DateTime>(json['removedAt'], const ServerDateTimeConverter().fromJson),
  deleted: json['deleted'] as bool? ?? false,
  isPresent: json['isPresent'] as bool? ?? false,
);

Map<String, dynamic> _$ChatUserStateToJson(ChatUserState instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'chatUserStateId': instance.chatUserStateId,
  'chatRoomId': instance.chatRoomId,
  'memberId': instance.memberId,
  'leftAt': _$JsonConverterToJson<String, DateTime>(instance.leftAt, const ServerDateTimeConverter().toJson),
  'removedAt': _$JsonConverterToJson<String, DateTime>(instance.removedAt, const ServerDateTimeConverter().toJson),
  'deleted': instance.deleted,
  'isPresent': instance.isPresent,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
