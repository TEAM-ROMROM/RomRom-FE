// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatMessage _$ChatMessageFromJson(Map<String, dynamic> json) => ChatMessage(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  chatMessageId: json['chatMessageId'] as String?,
  chatRoomId: json['chatRoomId'] as String?,
  senderId: json['senderId'] as String?,
  recipientId: json['recipientId'] as String?,
  content: json['content'] as String?,
  imageUrls: (json['imageUrls'] as List<dynamic>?)?.map((e) => e as String).toList(),
  type: $enumDecodeNullable(_$MessageTypeEnumMap, json['type']),
  isProfanityDetected: json['isProfanityDetected'] as bool?,
  latitude: (json['latitude'] as num?)?.toDouble(),
  longitude: (json['longitude'] as num?)?.toDouble(),
  isDeleted: json['isDeleted'] as bool?,
  appointment: json['appointment'] == null
      ? null
      : ChatAppointment.fromJson(json['appointment'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ChatMessageToJson(ChatMessage instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'chatMessageId': instance.chatMessageId,
  'chatRoomId': instance.chatRoomId,
  'senderId': instance.senderId,
  'recipientId': instance.recipientId,
  'content': instance.content,
  'imageUrls': instance.imageUrls,
  'type': _$MessageTypeEnumMap[instance.type],
  'isProfanityDetected': instance.isProfanityDetected,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'isDeleted': instance.isDeleted,
  'appointment': instance.appointment?.toJson(),
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

const _$MessageTypeEnumMap = {
  MessageType.text: 'TEXT',
  MessageType.image: 'IMAGE',
  MessageType.system: 'SYSTEM',
  MessageType.location: 'LOCATION',
  MessageType.tradeCompleteRequest: 'TRADE_COMPLETE_REQUEST',
  MessageType.tradeCompleteRequestCanceled: 'TRADE_COMPLETE_REQUEST_CANCELED',
  MessageType.tradeCompleteRequestRejected: 'TRADE_COMPLETE_REQUEST_REJECTED',
  MessageType.tradeCompleted: 'TRADE_COMPLETED',
};

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
