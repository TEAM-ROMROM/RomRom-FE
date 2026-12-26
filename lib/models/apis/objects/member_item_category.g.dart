// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_item_category.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberItemCategory _$MemberItemCategoryFromJson(Map<String, dynamic> json) => MemberItemCategory(
  memberItemCategoryId: json['memberItemCategoryId'] as String?,
  itemCategory: json['itemCategory'] as String?,
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
);

Map<String, dynamic> _$MemberItemCategoryToJson(MemberItemCategory instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'memberItemCategoryId': instance.memberItemCategoryId,
  'itemCategory': instance.itemCategory,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
