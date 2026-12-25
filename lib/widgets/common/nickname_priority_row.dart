import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 말줄임 때도 남기는 동네 이름 최소 폭 (px)
const double _locationMinWidthPixels = 40;

/// 닉네임 우선 폭: 닉네임이 필요한 만큼 먼저, 남는 폭에 동네 (좁으면 동네부터 말줄임)
class NicknamePriorityRow extends StatelessWidget {
  final Widget nickname;
  final String location;
  final TextStyle locationStyle;
  // 닉네임 뒤 아이콘 등 (null > 없음)
  final Widget? nicknameSuffix;
  final double nicknameSuffixWidth;

  const NicknamePriorityRow({
    super.key,
    required this.nickname,
    required this.location,
    required this.locationStyle,
    this.nicknameSuffix,
    this.nicknameSuffixWidth = 0,
  });

  @override
  Widget build(BuildContext context) {
    final double gap = 8.w;
    // 짧은 동네 이름은 그 폭만 남김
    final painter = TextPainter(
      text: TextSpan(text: location, style: DefaultTextStyle.of(context).style.merge(locationStyle)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final double locationReservedWidth = min(painter.width.ceilToDouble(), _locationMinWidthPixels);
    painter.dispose();
    return LayoutBuilder(
      builder: (context, constraints) {
        final double reservedWidth = nicknameSuffixWidth + gap + locationReservedWidth;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: max(0, constraints.maxWidth - reservedWidth)),
              child: nickname,
            ),
            ?nicknameSuffix,
            SizedBox(width: gap),
            Flexible(
              child: Text(location, style: locationStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        );
      },
    );
  }
}
