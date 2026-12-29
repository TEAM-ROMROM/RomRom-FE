import 'package:flutter/material.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 자리 모양 한 조각 (글 한 줄, 사진, 버튼 자리)
class SkeletonBone extends StatelessWidget {
  const SkeletonBone({super.key, required this.width, required this.height, this.radius = 4});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Skeleton.leaf(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: AppColors.opacity10White, borderRadius: BorderRadius.circular(radius)),
      ),
    );
  }
}
