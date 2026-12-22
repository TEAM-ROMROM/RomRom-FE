import 'package:flutter/material.dart';
import 'package:romrom_fe/models/app_colors.dart';

/// 바텀시트 손잡이 (모든 시트 공통)
class AppSheetHandle extends StatelessWidget {
  const AppSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(color: AppColors.opacity30White, borderRadius: BorderRadius.circular(2)),
      ),
    );
  }
}
