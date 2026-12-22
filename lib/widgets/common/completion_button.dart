import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/models/app_motion.dart';
import 'package:romrom_fe/models/app_layout.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';
import 'package:romrom_fe/widgets/common/loading_indicator.dart';

class CompletionButton extends StatelessWidget {
  final bool isEnabled; // 버튼 활성화
  final bool isLoading; // 로딩 상태
  final VoidCallback? enabledOnPressed; // 활성화 상태일 때 눌렀을 때 실행 함수
  final VoidCallback? disabledOnPressed; // 비활성화 상태일 때 눌렀을 때 실행 함수
  final String buttonText; // 버튼 중앙 문구

  // 색 정의
  final Color? enabledBackgroundColor; // 활성화 배경 색
  final Color? disabledBackgroundColor; // 비활성화 배경 색
  final Color? enabledTextColor; // 활성화 문구 색
  final Color? disabledTextColor; // 비활성화 문구 색

  final double buttonWidth;
  final double buttonHeight;

  const CompletionButton({
    super.key,
    required this.isEnabled,
    this.isLoading = false,
    this.enabledOnPressed,
    this.disabledOnPressed,
    required this.buttonText,
    this.enabledBackgroundColor,
    this.disabledBackgroundColor,
    this.enabledTextColor,
    this.disabledTextColor,
    this.buttonWidth = double.infinity,
    this.buttonHeight = AppLayout.mainButtonHeight,
  });

  @override
  Widget build(BuildContext context) {
    // 로딩 중이면 비활성화
    final bool effectiveEnabled = isEnabled && !isLoading;

    // 버튼 배경 색 결정
    final Color backgroundColor = effectiveEnabled
        ? enabledBackgroundColor ?? AppColors.completionButtonEnabledBackground
        : disabledBackgroundColor ?? AppColors.completionButtonDisabledBackground;

    // 버튼 문구 색 결정
    final Color textColor = effectiveEnabled
        ? enabledTextColor ?? AppColors.textColorBlack
        : disabledTextColor ?? AppColors.textColorBlack.withValues(alpha: 0.7);

    // 버튼 문구  결정
    final TextStyle buttonTextStyle = CustomTextStyles.p1.copyWith(color: textColor);

    // 버튼 rippleColor는 backgroundColor를 어둡게 한 색상으로 설정
    final Color highlightColor = darkenBlend(backgroundColor);

    return Center(
      child: AppPressable(
        onTap: effectiveEnabled ? enabledOnPressed : disabledOnPressed,
        enabled: effectiveEnabled,
        borderRadius: BorderRadius.circular(AppLayout.pillRadius),
        rippleColor: highlightColor,
        child: SizedBox(
          width: buttonWidth.w,
          height: buttonHeight,
          // 활성·비활성 배경색 전환
          child: AnimatedContainer(
            duration: AppMotion.durationFor(context, AppMotion.fast),
            curve: AppMotion.standard,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(AppLayout.pillRadius),
            ),
            child: Center(
              // 글자 <-> 로딩 표시 전환 (로딩 중이면 흰색 스피너)
              child: AnimatedSwitcher(
                duration: AppMotion.durationFor(context, AppMotion.fast),
                child: isLoading
                    ? const CommonLoadingIndicator.white()
                    : Text(buttonText, style: buttonTextStyle, textAlign: TextAlign.center, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
