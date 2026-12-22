import 'package:flutter/material.dart';
import 'package:romrom_fe/models/app_layout.dart';

/// 하단 주 버튼 아래 여백: 안전 영역 + 16 (모든 화면 공통)
/// SafeArea 안에서는 안전 영역이 이미 빠져 있어 16만 남음
class BottomActionPadding extends StatelessWidget {
  const BottomActionPadding({super.key, required this.child});

  final Widget child;

  /// Positioned.bottom 등 여백 숫자가 필요한 곳 (SafeArea 바깥 context 용)
  static double insetOf(BuildContext context) => MediaQuery.paddingOf(context).bottom + AppLayout.bottomActionGap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: insetOf(context)),
      child: child,
    );
  }
}
