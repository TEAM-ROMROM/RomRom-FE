import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/widgets/skeletons/skeleton_bone.dart';

/// 물품 검색 결과 로딩: 썸네일 + 이름·분류·가격 줄
class ItemSearchResultSkeleton extends StatelessWidget {
  const ItemSearchResultSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      itemCount: 6,
      itemBuilder: (_, _) => Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Row(
          children: [
            SkeletonBone(width: 90.w, height: 90.w),
            SizedBox(width: 16.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBone(width: 160.w, height: 15),
                SizedBox(height: 10.h),
                SkeletonBone(width: 100.w, height: 11),
                SizedBox(height: 12.h),
                SkeletonBone(width: 80.w, height: 15),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
