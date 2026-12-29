import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/widgets/skeletons/skeleton_bone.dart';

/// 채팅방 로딩: 상대 이름 줄, 거래 카드, 좌우 말풍선, 입력창
class ChatRoomSkeleton extends StatelessWidget {
  const ChatRoomSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bubble({required bool isMine, required double width}) => Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 12.h),
        child: SkeletonBone(width: width, height: 40, radius: 10),
      ),
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 16.h),
            SkeletonBone(width: 140.w, height: 20),
            SizedBox(height: 24.h),
            Row(
              children: [
                SkeletonBone(width: 48.w, height: 48.w),
                SizedBox(width: 16.w),
                SkeletonBone(width: 160.w, height: 32),
                const Spacer(),
                SkeletonBone(width: 48.w, height: 48.w),
              ],
            ),
            const Spacer(),
            bubble(isMine: false, width: 200.w),
            bubble(isMine: false, width: 140.w),
            bubble(isMine: true, width: 180.w),
            bubble(isMine: false, width: 230.w),
            bubble(isMine: true, width: 120.w),
            SizedBox(height: 8.h),
            const SkeletonBone(width: double.infinity, height: 48, radius: 100),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );
  }
}
