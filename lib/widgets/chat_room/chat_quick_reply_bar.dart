// 채팅 입력창 위 빠른 답장 줄: 가로 스크롤 문구 칩(탭 > 입력창에 넣기, 전송 안 함) + 끝에 편집 버튼
import 'package:flutter/material.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_layout.dart';
import 'package:romrom_fe/models/app_motion.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';

class ChatQuickReplyBar extends StatelessWidget {
  // 문구 줄 오른쪽 끝이 옅어지는 폭
  static const double _scrollFadeWidth = 24;

  // 노출 여부 (입력 가능·포커스·빈 입력일 때 true)
  final bool isVisible;
  final ValueChanged<String> onPhraseSelected;
  // 보일 문구 (null: 불러오는 중 > 줄 숨김, 빈 목록: 추가 버튼만)
  final List<String>? phrases;
  final VoidCallback onEditPressed;

  const ChatQuickReplyBar({
    super.key,
    required this.isVisible,
    required this.phrases,
    required this.onPhraseSelected,
    required this.onEditPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: AppMotion.durationFor(context, AppMotion.fast),
      curve: AppMotion.standard,
      alignment: Alignment.bottomCenter,
      child: isVisible && phrases != null ? _buildPhraseRow(context, phrases!) : const SizedBox(width: double.infinity),
    );
  }

  Widget _buildPhraseRow(BuildContext context, List<String> visiblePhrases) {
    // 입력창 밖 탭으로 키보드가 닫히지 않게 입력 탭 영역으로 묶음, 높이는 글자 크기 따라 (iPad·큰 글씨 잘림 방지)
    final hasPhrases = visiblePhrases.isNotEmpty;
    return TextFieldTapRegion(
      child: Padding(
        padding: const EdgeInsets.only(top: 8, right: 16),
        // 편집 버튼 높이를 문구 칩에 맞춤
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasPhrases)
                Expanded(child: _buildFadingEdge(_buildPhraseScroller(visiblePhrases)))
              else
                const SizedBox(width: 16),
              // 문구가 많아도 보이도록 스크롤 밖 줄 끝에 고정
              _buildEditButton(context, hasPhrases: hasPhrases),
            ],
          ),
        ),
      ),
    );
  }

  /// 오른쪽 끝을 옅게 > 잘린 것이 아니라 더 있음
  Widget _buildFadingEdge(Widget child) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: const [AppColors.textColorWhite, AppColors.textColorWhite, AppColors.transparent],
        stops: [0, (1 - _scrollFadeWidth / bounds.width).clamp(0, 1), 1],
      ).createShader(bounds),
      child: child,
    );
  }

  Widget _buildPhraseScroller(List<String> visiblePhrases) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // 끝까지 밀면 마지막 칩은 옅어지지 않음
      padding: const EdgeInsets.only(left: 16, right: _scrollFadeWidth),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, phrase) in visiblePhrases.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            _buildPhraseChip(phrase),
          ],
        ],
      ),
    );
  }

  Widget _buildPhraseChip(String phrase) {
    return _buildChip(
      onTap: () => onPhraseSelected(phrase),
      child: Text(phrase, style: _chipTextStyle),
    );
  }

  /// 편집 시트 열기 (문구가 모두 지워지면 글자까지 보여 다시 추가할 길을 알림)
  Widget _buildEditButton(BuildContext context, {required bool hasPhrases}) {
    final iconSize = MediaQuery.textScalerOf(context).scale(16);
    return Semantics(
      button: true,
      label: '빠른 답장 편집',
      excludeSemantics: true,
      onTap: onEditPressed,
      child: _buildChip(
        onTap: onEditPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(hasPhrases ? AppIcons.edit : AppIcons.addItemPlus, size: iconSize, color: AppColors.opacity60White),
            if (!hasPhrases) ...[const SizedBox(width: 6), Text('빠른 답장 추가', style: _chipTextStyle)],
          ],
        ),
      ),
    );
  }

  TextStyle get _chipTextStyle =>
      CustomTextStyles.p3.copyWith(color: AppColors.textColorWhite, fontWeight: FontWeight.w400);

  Widget _buildChip({required VoidCallback onTap, required Widget child}) {
    return AppPressable(
      onTap: onTap,
      enableRipple: false,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.secondaryBlack1,
          borderRadius: BorderRadius.circular(AppLayout.pillRadius),
          border: Border.all(color: AppColors.opacity10White),
        ),
        child: child,
      ),
    );
  }
}
