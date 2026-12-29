import 'package:flutter/material.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_motion.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 스켈레톤 반짝임 효과 (앱 공통, '동작 줄이기'면 단색 고정)
PaintingEffect appSkeletonEffect(BuildContext context) => AppMotion.isReduced(context)
    ? const SolidColorEffect(color: AppColors.opacity10White)
    : const ShimmerEffect(baseColor: AppColors.opacity10White, highlightColor: AppColors.opacity30White);

/// 앱 전역 공통 스켈레톤 로딩 래퍼 (영역을 꽉 채우는 본문용, Sliver 불가)
///
/// - 로딩 중: [AppMotion.skeletonDelay] 뒤 자리 모양이 서서히 나타남
/// - 로딩 완료: fade 전환으로 실제 child 표시
///
/// ```dart
/// AppSkeleton(isLoading: _isLoading, skeleton: const MyListSkeleton(), child: _buildContent())
/// ```
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    required this.isLoading,
    required this.skeleton,
    required this.child,
    this.fadeDuration = AppMotion.fast,
  });

  final bool isLoading;

  /// 로딩 중 표시할 스켈레톤 위젯
  final Widget skeleton;

  /// 로딩 완료 후 표시할 실제 콘텐츠
  final Widget child;

  /// skeleton ↔ child 전환 fade 시간 (기본: 200ms)
  final Duration fadeDuration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.durationFor(context, fadeDuration),
      switchInCurve: AppMotion.entry,
      switchOutCurve: AppMotion.entry,
      layoutBuilder: (currentChild, previousChildren) =>
          Stack(fit: StackFit.expand, children: [...previousChildren, ?currentChild]),
      child: isLoading ? _buildDelayedSkeleton(context) : KeyedSubtree(key: const ValueKey('content'), child: child),
    );
  }

  /// 대기 시간 동안 투명 > fade 로 등장 (Timer 없이 애니메이션 구간으로 처리)
  Widget _buildDelayedSkeleton(BuildContext context) {
    final totalDuration = AppMotion.skeletonDelay + AppMotion.fast;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('skeleton'),
      tween: Tween(begin: 0, end: 1),
      duration: totalDuration,
      curve: Interval(AppMotion.skeletonDelay.inMilliseconds / totalDuration.inMilliseconds, 1),
      builder: (_, opacity, skeletonChild) => Opacity(opacity: opacity, child: skeletonChild),
      child: Skeletonizer(
        enabled: true,
        effect: appSkeletonEffect(context),
        textBoneBorderRadius: const TextBoneBorderRadius.fromHeightFactor(.3),
        ignoreContainers: true,
        child: skeleton,
      ),
    );
  }
}
