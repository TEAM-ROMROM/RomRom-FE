import 'package:flutter/material.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/widgets/common/empty_state_view.dart';

/// 요청하기 빈 상태: 교환에 쓸 내 물품 없음 안내 + 돌아가기
class TradeRequestEmptyMyItems extends StatelessWidget {
  final VoidCallback onBackPressed;

  const TradeRequestEmptyMyItems({super.key, required this.onBackPressed});

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      icon: AppIcons.itmeRegisterImage,
      centerText: '등록된 물품이 없습니다',
      descriptionText: '교환 요청을 하려면 먼저 물품을 등록해주세요.',
      buttonText: '돌아가기',
      onButtonTap: onBackPressed,
    );
  }
}
