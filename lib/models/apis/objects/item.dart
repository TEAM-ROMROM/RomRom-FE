// lib/models/apis/objects/item.dart
import 'package:romrom_fe/utils/server_date_time.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:romrom_fe/models/apis/objects/base_entity.dart';
import 'package:romrom_fe/models/apis/objects/member.dart';
import 'package:romrom_fe/models/apis/objects/item_image.dart';

part 'item.g.dart';

@JsonSerializable(explicitToJson: true)
@ServerDateTimeConverter()
class Item extends BaseEntity {
  final String? itemId;
  final Member? member;
  final List<ItemImage>? itemImages;
  final String? itemName;
  final String? itemDescription;
  final String? itemCategory;
  final String? itemCondition;
  final String? itemStatus;
  final List<String>? itemTradeOptions;
  final int? likeCount;
  final int? price;
  final double? longitude;
  final double? latitude;
  final bool? isAiPredictedPrice;

  /// 희망 교환 카테고리 서버 이름 목록 (0~3개, 구버전 서버·미설정 > null 또는 빈 목록) (#1008)
  final List<String>? wantedItemCategories;

  /// 우선노출(롬업) 종료 시각 (노출 이력 없으면 null)
  final DateTime? promotionExpiresAt;

  /// 우선노출 활성 여부 (서버 응답 시점 기준)
  final bool? isPromoted;

  /// 현재 회원 좋아요 여부 (피드 목록·상세 응답, 구버전 서버 > null)
  final bool? isLiked;

  /// 예약중 여부 (채팅이 시작된 진행 중 거래 있음, 구버전 서버 > null)
  final bool? isReserved;

  @JsonKey(includeFromJson: true)
  String? address;

  Item({
    super.createdDate,
    super.updatedDate,
    this.itemId,
    this.member,
    this.itemImages,
    this.itemName,
    this.itemDescription,
    this.itemCategory,
    this.itemCondition,
    this.itemStatus,
    this.itemTradeOptions,
    this.likeCount,
    this.price,
    this.longitude,
    this.latitude,
    this.isAiPredictedPrice,
    this.wantedItemCategories,
    this.promotionExpiresAt,
    this.isPromoted,
    this.isLiked,
    this.isReserved,
    this.address, // 선택적 주입 가능
  });

  factory Item.fromJson(Map<String, dynamic> json) => _$ItemFromJson(json);
  @override
  Map<String, dynamic> toJson() => _$ItemToJson(this);
}

extension ItemImageX on Item {
  List<String> get imageUrlList => itemImages?.map((e) => e.imageUrl).whereType<String>().toList() ?? const [];
  String? get primaryImageUrl => imageUrlList.isNotEmpty ? imageUrlList.first : null;
}

/// 우선노출 활성 판정: 종료 시각 있으면 현재 시각 기준 (만료 > 비활성), 없으면 서버 isPromoted
extension ItemPromotionX on Item {
  bool isPromotionActiveAt(DateTime now) {
    final expiresAt = promotionExpiresAt;
    if (expiresAt != null) return now.isBefore(expiresAt);
    return isPromoted ?? false;
  }

  /// 남은 노출 시간 (비활성·종료 시각 없음 > null)
  Duration? promotionRemainingAt(DateTime now) {
    final expiresAt = promotionExpiresAt;
    if (expiresAt == null || !isPromotionActiveAt(now)) return null;
    return expiresAt.difference(now);
  }
}

/// 표시 주소 (address 미채움 > '미지정', 채움은 ItemAddressResolver)
extension ItemLocationX on Item {
  String get displayLocation => address ?? '미지정';
}
