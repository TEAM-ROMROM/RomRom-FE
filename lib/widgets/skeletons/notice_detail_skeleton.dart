import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/widgets/skeletons/skeleton_bone.dart';

/// 공지 상세 로딩: 제목, 작성일, 본문 줄
class NoticeDetailSkeleton extends StatelessWidget {
  const NoticeDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBone(width: 220.w, height: 18),
          const SizedBox(height: 10),
          SkeletonBone(width: 90.w, height: 11),
          const SizedBox(height: 24),
          for (final lineWidth in [345.w, 330.w, 345.w, 260.w, 345.w, 190.w]) ...[
            SkeletonBone(width: lineWidth, height: 13),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
