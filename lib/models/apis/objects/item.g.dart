// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Item _$ItemFromJson(Map<String, dynamic> json) => Item(
  createdDate: _$JsonConverterFromJson<String, DateTime>(json['createdDate'], const ServerDateTimeConverter().fromJson),
  updatedDate: _$JsonConverterFromJson<String, DateTime>(json['updatedDate'], const ServerDateTimeConverter().fromJson),
  itemId: json['itemId'] as String?,
  member: json['member'] == null ? null : Member.fromJson(json['member'] as Map<String, dynamic>),
  itemImages: (json['itemImages'] as List<dynamic>?)
      ?.map((e) => ItemImage.fromJson(e as Map<String, dynamic>))
      .toList(),
  itemName: json['itemName'] as String?,
  itemDescription: json['itemDescription'] as String?,
  itemCategory: json['itemCategory'] as String?,
  itemCondition: json['itemCondition'] as String?,
  itemStatus: json['itemStatus'] as String?,
  itemTradeOptions: (json['itemTradeOptions'] as List<dynamic>?)?.map((e) => e as String).toList(),
  likeCount: (json['likeCount'] as num?)?.toInt(),
  price: (json['price'] as num?)?.toInt(),
  longitude: (json['longitude'] as num?)?.toDouble(),
  latitude: (json['latitude'] as num?)?.toDouble(),
  isAiPredictedPrice: json['isAiPredictedPrice'] as bool?,
  wantedItemCategories: (json['wantedItemCategories'] as List<dynamic>?)?.map((e) => e as String).toList(),
  promotionExpiresAt: _$JsonConverterFromJson<String, DateTime>(
    json['promotionExpiresAt'],
    const ServerDateTimeConverter().fromJson,
  ),
  isPromoted: json['isPromoted'] as bool?,
  isLiked: json['isLiked'] as bool?,
  isReserved: json['isReserved'] as bool?,
  address: json['address'] as String?,
);

Map<String, dynamic> _$ItemToJson(Item instance) => <String, dynamic>{
  'createdDate': _$JsonConverterToJson<String, DateTime>(instance.createdDate, const ServerDateTimeConverter().toJson),
  'updatedDate': _$JsonConverterToJson<String, DateTime>(instance.updatedDate, const ServerDateTimeConverter().toJson),
  'itemId': instance.itemId,
  'member': instance.member?.toJson(),
  'itemImages': instance.itemImages?.map((e) => e.toJson()).toList(),
  'itemName': instance.itemName,
  'itemDescription': instance.itemDescription,
  'itemCategory': instance.itemCategory,
  'itemCondition': instance.itemCondition,
  'itemStatus': instance.itemStatus,
  'itemTradeOptions': instance.itemTradeOptions,
  'likeCount': instance.likeCount,
  'price': instance.price,
  'longitude': instance.longitude,
  'latitude': instance.latitude,
  'isAiPredictedPrice': instance.isAiPredictedPrice,
  'wantedItemCategories': instance.wantedItemCategories,
  'promotionExpiresAt': _$JsonConverterToJson<String, DateTime>(
    instance.promotionExpiresAt,
    const ServerDateTimeConverter().toJson,
  ),
  'isPromoted': instance.isPromoted,
  'isLiked': instance.isLiked,
  'isReserved': instance.isReserved,
  'address': instance.address,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);
