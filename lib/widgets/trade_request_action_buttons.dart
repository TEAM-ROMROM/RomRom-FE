import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/utils/app_test_keys.dart';
import 'package:romrom_fe/widgets/common/completion_button.dart';

/// 교환 요청 화면 하단 버튼: 취소, 요청하기 (비활성·진행 중 > 탭 무시)
class TradeRequestActionButtons extends StatelessWidget {
  final bool isRequestDisabled;
  final bool isRequestLoading;
  final VoidCallback onCancel;
  final VoidCallback onRequest;

  const TradeRequestActionButtons({
    super.key,
    required this.isRequestDisabled,
    required this.isRequestLoading,
    required this.onCancel,
    required this.onRequest,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: CompletionButton(
            isEnabled: true,
            buttonText: '취소',
            enabledBackgroundColor: AppColors.secondaryBlack1,
            enabledTextColor: AppColors.textColorWhite,
            enabledOnPressed: onCancel,
          ),
        ),
        SizedBox(width: 7.w),
        Expanded(
          child: CompletionButton(
            key: AppTestKeys.tradeRequestSubmitButton,
            isEnabled: !isRequestDisabled,
            isLoading: isRequestLoading,
            buttonText: '요청하기',
            enabledOnPressed: onRequest,
          ),
        ),
      ],
    );
  }
}
