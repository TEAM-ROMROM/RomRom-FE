// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_room.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatRoom _$ChatRoomFromJson(Map<String, dynamic> json) => ChatRoom(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  chatRoomId: json['chatRoomId'] as String?,
  tradeReceiver: json['tradeReceiver'] == null ? null : Member.fromJson(json['tradeReceiver'] as Map<String, dynamic>),
  tradeSender: json['tradeSender'] == null ? null : Member.fromJson(json['tradeSender'] as Map<String, dynamic>),
  tradeRequestHistory: json['tradeRequestHistory'] == null
      ? null
      : TradeRequestHistory.fromJson(json['tradeRequestHistory'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ChatRoomToJson(ChatRoom instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'chatRoomId': instance.chatRoomId,
  'tradeReceiver': instance.tradeReceiver?.toJson(),
  'tradeSender': instance.tradeSender?.toJson(),
  'tradeRequestHistory': instance.tradeRequestHistory?.toJson(),
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
