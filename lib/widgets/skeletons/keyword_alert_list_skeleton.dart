import 'package:flutter/material.dart';
import 'package:romrom_fe/widgets/skeletons/skeleton_bone.dart';

/// 키워드 목록 로딩: 키워드 줄 상자
class KeywordAlertListSkeleton extends StatelessWidget {
  const KeywordAlertListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, _) => const SkeletonBone(width: double.infinity, height: 48, radius: 10),
    );
  }
}
