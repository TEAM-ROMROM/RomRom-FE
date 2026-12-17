import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/widgets/chat_room_list_item.dart';

void main() {
  testWidgets('긴 닉네임·동네 > 채팅 목록 행 넘침 없음 (#1047)', (tester) async {
    // 좁은 iPhone 폭
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(393, 852),
        builder: (context, child) => MaterialApp(
          home: Scaffold(
            body: ChatRoomListItem(
              nickname: '아주아주긴닉네임을가진사람-12345',
              location: '성수2가제3동아파트단지앞',
              lastMessageTimeLabel: '12월 17일',
              messagePreview: '안녕하세요',
              unreadCount: 120,
              isNotificationMuted: true,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
