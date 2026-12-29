import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/widgets/skeletons/skeleton_bone.dart';

/// 차단 목록 로딩: 프로필 + 닉네임·위치 + 버튼
class BlockedMemberListSkeleton extends StatelessWidget {
  const BlockedMemberListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
      itemCount: 5,
      itemBuilder: (_, _) => Padding(
        padding: EdgeInsets.only(bottom: 33.h),
        child: Row(
          children: [
            SkeletonBone(width: 50.w, height: 50.w, radius: 100),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBone(width: 110.w, height: 15),
                  SizedBox(height: 10.h),
                  SkeletonBone(width: 80.w, height: 11),
                ],
              ),
            ),
            SkeletonBone(width: 76.w, height: 34.h),
          ],
        ),
      ),
    );
  }
}
