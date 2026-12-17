import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:romrom_fe/enums/item_trade_option.dart';
import 'package:romrom_fe/enums/trade_status.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/widgets/common/request_management_trade_option_tag.dart';
import 'package:romrom_fe/widgets/common/romrom_context_menu.dart';
import 'package:romrom_fe/widgets/common/trade_status_tag.dart';
import 'package:romrom_fe/widgets/common/trade_request_note.dart';
import 'package:romrom_fe/widgets/common/error_image_placeholder.dart';
import 'package:romrom_fe/widgets/common/cached_image.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';
import 'package:romrom_fe/widgets/user_profile_circular_avatar.dart';

/// 받은 요청 카드: 요청 물품 이미지·이름, 요청자, 주소·요청 시각, 요청 거래 방식·추가금·한 줄 메시지, 거래 상태
class RequestListItemCardWidget extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String address;
  // 요청 시각 (null > 시간 표시 생략)
  final DateTime? requestedDate;
  // 요청자 닉네임·프로필 (응답에 없으면 null > 요청자 행 생략)
  final String? requesterNickname;
  final String? requesterProfileUrl;
  final bool isNew; // 새로운 요청 여부
  final List<ItemTradeOption> tradeOptions;
  final TradeStatus tradeStatus;
  // 요청 시 적은 추가금·한 줄 메시지 (없으면 null)
  final int? extraChargeAmount;
  final String? requestMessage;
  final VoidCallback onMenuTap;
  final VoidCallback? onTap;

  const RequestListItemCardWidget({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.address,
    required this.requestedDate,
    this.requesterNickname,
    this.requesterProfileUrl,
    this.isNew = false,
    required this.tradeOptions,
    required this.tradeStatus,
    this.extraChargeAmount,
    this.requestMessage,
    required this.onMenuTap,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 345.w,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 이미지 + 텍스트 영역 (메뉴 제외한 터치 영역)
            Expanded(
              child: AppPressable(
                onTap: onTap,
                scaleDown: AppPressable.scaleCard,
                enableRipple: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 이미지
                    Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: SizedBox(
                        width: 70.w,
                        height: 70.w,
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(4.r)),
                          child: ClipRRect(borderRadius: BorderRadius.circular(4.r), child: _buildImage(imageUrl)),
                        ),
                      ),
                    ),
                    // 왼쪽 텍스트 영역
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              // 제목 (7자 제한)
                              Text(
                                title.length > 8 ? '${title.substring(0, 8)}...' : title,
                                style: CustomTextStyles.p1.copyWith(fontWeight: FontWeight.w500),
                              ),
                              if (isNew) ...[
                                SizedBox(width: 8.w),
                                SvgPicture.asset('assets/images/redNew.svg', width: 16.w, height: 16.w),
                              ],
                            ],
                          ),

                          if (_hasRequesterNickname) ...[const SizedBox(height: 6), _buildRequesterRow()],

                          const SizedBox(height: 8),

                          Row(
                            children: [
                              // 주소
                              Flexible(
                                child: Text(
                                  address,
                                  style: CustomTextStyles.p3.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.opacity60White,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              // 요청 시각 (없으면 중간점까지 생략)
                              if (requestedDate != null) ...[
                                SizedBox(width: 4.w),
                                Container(
                                  width: 2.w,
                                  height: 2.w,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.opacity60White,
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  getTimeAgo(requestedDate!),
                                  style: CustomTextStyles.p3.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.opacity60White,
                                  ),
                                ),
                              ],
                            ],
                          ),

                          const SizedBox(height: 11),

                          // 거래 옵션 태그들 (줄바꿈 방지)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: tradeOptions
                                  .map(
                                    (option) => Padding(
                                      padding: EdgeInsets.only(right: 4.w),
                                      child: RequestManagementTradeOptionTag(option: option),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),

                          if (extraChargeAmount != null || requestMessage != null) ...[
                            const SizedBox(height: 8),
                            TradeRequestNote(extraChargeAmount: extraChargeAmount, requestMessage: requestMessage),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 오른쪽 메뉴 버튼 (AppPressable 밖 — 누를 때 카드 전체 안 줄어듦)
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // 메뉴 아이콘
                RomRomContextMenu(
                  items: [
                    ContextMenuItem(
                      id: 'delete',
                      icon: AppIcons.trash,
                      iconColor: AppColors.itemOptionsMenuRedIcon,
                      title: '삭제',
                      textColor: AppColors.itemOptionsMenuRedText,
                      onTap: onMenuTap,
                    ),
                  ],
                ),

                // 거래 상태 태그
                TradeStatusTagWidget(status: tradeStatus),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasRequesterNickname => requesterNickname?.isNotEmpty ?? false;

  /// 요청자 행: 프로필 + 닉네임 (한 줄 말줄임)
  Widget _buildRequesterRow() {
    return Row(
      children: [
        UserProfileCircularAvatar(
          avatarSize: Size(16.w, 16.w),
          profileUrl: requesterProfileUrl,
          hasBorder: false,
          isDeleteAccount: false,
        ),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            requesterNickname!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: CustomTextStyles.p3.copyWith(fontWeight: FontWeight.w500, color: AppColors.opacity80White),
          ),
        ),
      ],
    );
  }

  /// 이미지 로드 위젯
  Widget _buildImage(String imageUrl) {
    if (imageUrl.isEmpty) {
      return const ErrorImagePlaceholder();
    }

    return CachedImage(imageUrl: imageUrl, fit: BoxFit.cover, errorWidget: const ErrorImagePlaceholder());
  }
}
