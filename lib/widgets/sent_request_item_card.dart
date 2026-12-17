import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/enums/item_trade_option.dart';
import 'package:romrom_fe/enums/sent_request_progress.dart';
import 'package:romrom_fe/enums/trade_status.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';
import 'package:romrom_fe/widgets/common/request_management_trade_option_tag.dart';
import 'package:romrom_fe/widgets/common/trade_status_tag.dart';
import 'package:romrom_fe/widgets/common/error_image_placeholder.dart';
import 'package:romrom_fe/widgets/common/cached_image.dart';
import 'package:romrom_fe/widgets/common/romrom_context_menu.dart';
import 'package:romrom_fe/widgets/common/sent_request_progress_tag.dart';
import 'package:romrom_fe/widgets/common/trade_request_note.dart';
import 'package:romrom_fe/widgets/user_profile_circular_avatar.dart';
import 'package:romrom_fe/utils/common_utils.dart';

class SentRequestItemCard extends StatelessWidget {
  final String myItemImageUrl;
  final String otherItemImageUrl;
  final String otherUserProfileUrl;
  final String title;
  final String location;
  // 요청 시각 (null > 시간 표시 생략)
  final DateTime? requestedDate;
  final List<ItemTradeOption> tradeOptions;
  final TradeStatus? tradeStatus;
  // 대기·확인함·거절됨 표시 (채팅 중·교환완료 > null)
  final SentRequestProgress? sentRequestProgress;
  // 요청 시 적은 추가금·한 줄 메시지 (없으면 null)
  final int? extraChargeAmount;
  final String? requestMessage;
  // 메뉴 '수정' 노출 여부 (서버가 대기 상태 요청만 수정 허용)
  final bool canEdit;
  final VoidCallback? onEditTap;
  final VoidCallback? onCancelTap;
  final VoidCallback? onTap;

  const SentRequestItemCard({
    super.key,
    required this.myItemImageUrl,
    required this.otherItemImageUrl,
    required this.otherUserProfileUrl,
    required this.title,
    required this.location,
    required this.requestedDate,
    required this.tradeOptions,
    this.tradeStatus,
    this.sentRequestProgress,
    this.extraChargeAmount,
    this.requestMessage,
    this.canEdit = true,
    this.onEditTap,
    this.onCancelTap,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      scaleDown: AppPressable.scaleCard,
      enableRipple: false,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        width: 361.w,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10.r), color: AppColors.secondaryBlack1),
        child: Column(
          children: [
            _buildTopImageSection(), // 상단 이미지 영역
            _buildBottomInfoSection(context), // 하단 정보 영역
          ],
        ),
      ),
    );
  }

  /// 상단 이미지 영역
  Widget _buildTopImageSection() {
    return SizedBox(
      height: 88.h,
      child: Stack(
        children: [
          Row(
            children: [
              _buildItemImage(myItemImageUrl, isLeft: true),
              _buildItemImage(otherItemImageUrl, isLeft: false),
            ],
          ),
          _buildCenterExchangeIcon(), // 중앙 교환 아이콘
        ],
      ),
    );
  }

  /// 하단 정보 영역
  Widget _buildBottomInfoSection(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTitle(),
              SizedBox(height: 8.h),
              _buildLocationAndTime(),
              const SizedBox(height: 12),
              _buildTagsAndStatus(),
              if (extraChargeAmount != null || requestMessage != null) ...[
                const SizedBox(height: 8),
                TradeRequestNote(extraChargeAmount: extraChargeAmount, requestMessage: requestMessage),
              ],
            ],
          ),
        ),
        // 교환완료·거절됨: 수정·취소 불가 > 메뉴 숨김
        if (tradeStatus != TradeStatus.traded && sentRequestProgress != SentRequestProgress.rejected) _buildMenuIcon(),
      ],
    );
  }

  /// 개별 아이템 이미지 빌더
  Widget _buildItemImage(String imageUrl, {required bool isLeft}) {
    return Expanded(
      child: Container(
        height: 88.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: isLeft ? Radius.circular(10.r) : Radius.zero,
            topRight: isLeft ? Radius.zero : Radius.circular(10.r),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  topLeft: isLeft ? Radius.circular(10.r) : Radius.zero,
                  topRight: isLeft ? Radius.zero : Radius.circular(10.r),
                ),
                child: imageUrl.isEmpty
                    ? const ErrorImagePlaceholder()
                    : CachedImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorWidget: const ErrorImagePlaceholder(),
                      ),
              ),
            ),
            if (!isLeft) _buildProfileImage(),
          ],
        ),
      ),
    );
  }

  /// 중앙 교환 아이콘
  Widget _buildCenterExchangeIcon() {
    return Center(
      child: Container(
        width: 32.w,
        height: 32.h,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.secondaryBlack1),
        child: Center(
          child: Icon(AppIcons.change, size: 20.w, color: AppColors.primaryYellow),
        ),
      ),
    );
  }

  /// 제목 빌더
  Widget _buildTitle() {
    return Text(
      title,
      style: CustomTextStyles.p2.copyWith(color: AppColors.textColorWhite, fontWeight: FontWeight.w500),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// 위치와 시간 빌더
  Widget _buildLocationAndTime() {
    return Row(
      children: [
        Flexible(
          child: Text(location, style: _buildSubTextStyle(), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        // 요청 시각 (없으면 중간점까지 생략)
        if (requestedDate != null) ...[
          SizedBox(width: 2.w),
          Container(
            width: 2.w,
            height: 2.h,
            decoration: const BoxDecoration(color: AppColors.opacity60White, shape: BoxShape.circle),
          ),
          SizedBox(width: 2.w),
          Text(getTimeAgo(requestedDate!), style: _buildSubTextStyle()),
        ],
      ],
    );
  }

  /// 거래 옵션 태그와 상태 태그 빌더
  Widget _buildTagsAndStatus() {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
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
        ),
        if (tradeStatus == TradeStatus.chatting || tradeStatus == TradeStatus.traded)
          TradeStatusTagWidget(status: tradeStatus!)
        else if (sentRequestProgress != null)
          SentRequestProgressTag(progress: sentRequestProgress!),
      ],
    );
  }

  /// 우측 상단 메뉴 아이콘
  Widget _buildMenuIcon() {
    return Positioned(
      top: 16.h,
      right: 9.w,
      child: RomRomContextMenu(
        items: [
          if (canEdit)
            ContextMenuItem(
              id: 'edit',
              icon: AppIcons.edit,
              title: '수정',
              onTap: () {
                // 수정 액션
                onEditTap?.call();
              },
              showDividerAfter: true,
            ),
          ContextMenuItem(
            id: 'cancel',
            icon: AppIcons.trash,
            iconColor: AppColors.itemOptionsMenuRedIcon,
            title: '요청 취소',
            onTap: () {
              // 요청 취소 액션
              onCancelTap?.call();
            },
            textColor: AppColors.warningRed,
          ),
        ],
        customTrigger: Icon(Icons.more_vert, size: 24.w, color: AppColors.textColorWhite),
      ),
    );
  }

  /// 프로필 이미지 빌더
  /// UserProfileCircularAvatar 사용: 원형 보장(width=height=24.w) + basicProfile.svg 폴백 내장
  Widget _buildProfileImage() {
    return Positioned(
      bottom: 8.h,
      right: 8.w,
      child: UserProfileCircularAvatar(
        avatarSize: Size(24.w, 24.w),
        profileUrl: otherUserProfileUrl.isEmpty ? null : otherUserProfileUrl,
        hasBorder: true,
        isDeleteAccount: false,
      ),
    );
  }

  /// 공통 서브 텍스트 스타일
  TextStyle _buildSubTextStyle() {
    return CustomTextStyles.p3.copyWith(color: AppColors.opacity60White, fontWeight: FontWeight.w500);
  }
}
