import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/widgets/skeletons/blocked_member_list_skeleton.dart';
import 'package:romrom_fe/widgets/common/app_skeleton.dart';
import 'package:romrom_fe/enums/account_status.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/models/apis/objects/member.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_motion.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/widgets/common/app_fade_slide_in.dart';
import 'package:romrom_fe/providers/member_block_provider.dart';
import 'package:romrom_fe/screens/profile/member_profile_screen.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/utils/error_utils.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';
import 'package:romrom_fe/widgets/common/empty_state_view.dart';
import 'package:romrom_fe/widgets/common_app_bar.dart';
import 'package:romrom_fe/widgets/user_profile_circular_avatar.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';

/// 차단 관리 화면
class BlockManagementScreen extends ConsumerStatefulWidget {
  const BlockManagementScreen({super.key});

  @override
  ConsumerState<BlockManagementScreen> createState() => _BlockManagementScreenState();
}

class _BlockManagementScreenState extends ConsumerState<BlockManagementScreen> {
  List<Member> _blockedMembers = [];
  bool _isLoading = true;
  // 목록 조회 실패 ("차단한 사용자 없음"과 구분 > 다시 시도 표시)
  bool _hasLoadError = false;

  @override
  void initState() {
    super.initState();
    _loadBlockedMembers();
  }

  /// 차단된 회원 목록 로드
  Future<void> _loadBlockedMembers() async {
    try {
      // 조회 + 차단 캐시 강제 시드는 provider 담당
      final blockedMembers = await ref.read(memberBlockProvider.notifier).fetchBlockedMembers();

      if (mounted) {
        setState(() {
          _blockedMembers = blockedMembers;
          _isLoading = false;
          _hasLoadError = false;
        });
      }
    } catch (e) {
      debugPrint('차단 회원 목록 로드 실패: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasLoadError = true;
        });
        CommonSnackBar.show(context: context, message: ErrorUtils.getErrorMessage(e), type: SnackBarType.error);
      }
    }
  }

  /// 다시 시도: 로딩 표시 > 재조회
  void _retryLoadBlockedMembers() {
    setState(() {
      _isLoading = true;
      _hasLoadError = false;
    });
    _loadBlockedMembers();
  }

  /// 차단 해제 처리 - 캐시에 위임
  Future<void> _handleUnblock(String memberId) => ref.read(memberBlockProvider.notifier).setBlocked(memberId, false);

  /// 다시 차단하기 처리 - 캐시에 위임
  Future<void> _handleBlock(String memberId) => ref.read(memberBlockProvider.notifier).setBlocked(memberId, true);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: CommonAppBar(title: '차단 관리', showBottomBorder: false, onBackPressed: () => Navigator.pop(context)),
      body: AppSkeleton(isLoading: _isLoading, skeleton: const BlockedMemberListSkeleton(), child: _buildContent()),
    );
  }

  /// 본문: 실패 > 다시 시도, 비었으면 안내, 그 외 > 목록
  Widget _buildContent() {
    if (_hasLoadError) {
      return EmptyStateView.error(centerText: '차단 목록을 불러오지 못했어요', onRetry: _retryLoadBlockedMembers);
    }
    return _blockedMembers.isEmpty ? _buildEmptyState() : _buildBlockedMembersList();
  }

  /// 빈 상태 위젯
  Widget _buildEmptyState() {
    return const EmptyStateView(icon: Icons.block_outlined, centerText: '차단한 사용자가 없어요');
  }

  /// 차단된 회원 목록 위젯
  Widget _buildBlockedMembersList() {
    return Padding(
      padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h), // Figma: 헤더에서 16px 아래
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        itemCount: _blockedMembers.length,
        separatorBuilder: (_, _) => Column(
          children: [
            SizedBox(height: 16.h), // 아이템 사이 간격
            const Divider(color: AppColors.opacity10White, thickness: 1),
            SizedBox(height: 16.h), // Divider 아래도 간격까지 원하면 유지
          ],
        ),
        itemBuilder: (context, index) {
          final member = _blockedMembers[index];
          return AppFadeSlideIn(
            delay: Duration(milliseconds: index * AppMotion.staggerDelayMs),
            child: _buildBlockedMemberItem(member),
          );
        },
      ),
    );
  }

  /// 차단된 회원 아이템 위젯
  Widget _buildBlockedMemberItem(Member member) {
    return AppPressable(
      enableRipple: false,
      scaleDown: AppPressable.scaleCard,
      onTap: () async {
        if (member.memberId != null) {
          // 프로필 화면 차단 상태 동기화는 memberBlockProvider 캐시로 자동 전파됨.
          // 캐시 사용 안 하면 result 기반 동기화가 필요하지만, 현재 이 PR 스코프 외.
          await context.navigateTo(screen: MemberProfileScreen(memberId: member.memberId!));
        }
      },
      child: Container(
        color: AppColors.transparent,
        child: Row(
          children: [
            // 프로필 이미지 (50x50px)
            UserProfileCircularAvatar(
              avatarSize: Size(50.w, 50.h),
              profileUrl: member.profileUrl,
              hasBorder: true,
              isDeleteAccount: member.accountStatus == AccountStatus.deleteAccount.serverName,
            ),
            SizedBox(width: 16.w), // Figma: 이미지 오른쪽 16px
            // 닉네임 및 위치
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Figma: 16px Medium
                  Text(member.nickname ?? '닉네임', style: CustomTextStyles.p1.copyWith(fontWeight: FontWeight.w500)),
                  SizedBox(height: 8.h), // Figma: 닉네임 아래 8px
                  // Figma: 12px Medium, opacity 60%
                  Text(
                    member.locationAddress ?? '위치 정보 없음',
                    style: CustomTextStyles.p3.copyWith(fontWeight: FontWeight.w500, color: AppColors.opacity60White),
                  ),
                ],
              ),
            ),

            // 차단/차단 해제 버튼
            _buildBlockButton(member.memberId!),
          ],
        ),
      ),
    );
  }

  /// 차단/차단 해제 버튼 (상태에 따라 디자인 변경)
  Widget _buildBlockButton(String memberId) {
    final isCurrentlyBlocked = ref.watch(memberBlockProvider.select((s) => s.isBlocked(memberId)));
    final isUnblocked = !isCurrentlyBlocked;

    return AppPressable(
      enableRipple: false,
      onTap: () => isUnblocked ? _handleBlock(memberId) : _handleUnblock(memberId),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4.r),
          color: isUnblocked ? AppColors.primaryYellow : AppColors.secondaryBlack1,
        ),
        child: Text(
          isUnblocked ? '차단하기' : '차단 해제',
          style: CustomTextStyles.p2.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: -0.32,
            color: isUnblocked ? AppColors.textColorBlack : AppColors.textColorWhite,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
        ),
      ),
    );
  }
}
