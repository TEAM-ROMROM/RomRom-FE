// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item_image.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemImage _$ItemImageFromJson(Map<String, dynamic> json) => ItemImage(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  itemImageId: json['itemImageId'] as String?,
  filePath: json['filePath'] as String?,
  imageUrl: json['imageUrl'] as String?,
);

Map<String, dynamic> _$ItemImageToJson(ItemImage instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'itemImageId': instance.itemImageId,
  'filePath': instance.filePath,
  'imageUrl': instance.imageUrl,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
