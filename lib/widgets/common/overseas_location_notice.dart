// 지도 위 국외 좌표 안내: 조회는 됐지만 주소가 없는 경우 (위치 선택 화면 공용)
import 'package:flutter/material.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';

class OverseasLocationNotice extends StatelessWidget {
  final String message;

  const OverseasLocationNotice({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(color: AppColors.opacity80Black, borderRadius: BorderRadius.circular(8)),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: CustomTextStyles.p2.copyWith(color: AppColors.textColorWhite),
      ),
    );
  }
}
