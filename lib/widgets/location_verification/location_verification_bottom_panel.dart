import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/models/app_colors.dart';

/// 동네 인증 지도 하단 판: 지도 위 글자·버튼이 읽히도록 어두운 배경 제공 (#1089)
class LocationVerificationBottomPanel extends StatelessWidget {
  final List<Widget> children;

  const LocationVerificationBottomPanel({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 4.h),
      decoration: BoxDecoration(color: AppColors.primaryBlack, borderRadius: BorderRadius.circular(20.r)),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
