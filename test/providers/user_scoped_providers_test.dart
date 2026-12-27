import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/item_status.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/models/apis/objects/item.dart';
import 'package:romrom_fe/models/apis/objects/member.dart';
import 'package:romrom_fe/models/apis/responses/member_response.dart';
import 'package:romrom_fe/providers/item_repository_provider.dart';
import 'package:romrom_fe/providers/member_profile_provider.dart';
import 'package:romrom_fe/providers/member_repository_provider.dart';
import 'package:romrom_fe/providers/my_items_provider.dart';
import 'package:romrom_fe/providers/user_scoped_providers.dart';
import 'package:romrom_fe/repositories/item_repository.dart';
import 'package:romrom_fe/repositories/member_repository.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';

/// 내 물건 repository 대역: 조회마다 회원별 다른 목록 (계정 전환 재현)
class _FakeItemRepository implements ItemRepository {
  int getMyItemsCallCount = 0;
  String currentMemberId = 'member-a';

  @override
  Future<List<Item>> getMyItems(ItemStatus status, {int pageSize = 100}) async {
    getMyItemsCallCount++;
    return status == ItemStatus.available ? [Item(itemId: '$currentMemberId-item')] : const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 회원 repository 대역: 조회 횟수 기록, 현재 회원 id 반환
class _FakeMemberRepository implements MemberRepository {
  int getMemberInfoCallCount = 0;
  String currentMemberId = 'member-a';

  @override
  Future<MemberResponse> getMemberInfo() async {
    getMemberInfoCallCount++;
    return MemberResponse(member: Member(memberId: currentMemberId));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 세션 종료 초기화 검증: 사용자 범위 provider 목록, 초기화 후 재조회·초기값 복귀
void main() {
  testWidgets('provider 가 navigatorKey context 로 부른 실패 안내가 화면에 뜬다 (#1156)', (tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(393, 852),
        builder: (_, _) => MaterialApp(navigatorKey: navigatorKey, home: const Scaffold()),
      ),
    );
    await tester.pumpAndSettle();

    CommonSnackBar.show(context: navigatorKey.currentContext!, message: '실패', type: SnackBarType.error);
    await tester.pump();

    expect(tester.takeException(), isNull);
    // noBreak 가 글자 사이에 넣는 결합 문자를 무시
    expect(find.textContaining('실'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  late _FakeItemRepository fakeItemRepository;
  late _FakeMemberRepository fakeMemberRepository;
  late ProviderContainer container;

  setUp(() {
    fakeItemRepository = _FakeItemRepository();
    fakeMemberRepository = _FakeMemberRepository();
    container = ProviderContainer(
      overrides: [
        itemRepositoryProvider.overrideWithValue(fakeItemRepository),
        memberRepositoryProvider.overrideWithValue(fakeMemberRepository),
      ],
    );
  });
  tearDown(() => container.dispose());

  test('초기화 > 비동기 provider 다음 조회 시 재조회, 새 계정 데이터 반환', () async {
    final previousItems = await container.read(myItemsProvider.future);
    final previousProfile = await container.read(memberProfileProvider.future);
    expect(previousItems.available.single.itemId, 'member-a-item');
    expect(previousProfile.member?.memberId, 'member-a');

    fakeItemRepository.currentMemberId = 'member-b';
    fakeMemberRepository.currentMemberId = 'member-b';
    invalidateUserScopedProviders(container.invalidate);

    final nextItems = await container.read(myItemsProvider.future);
    final nextProfile = await container.read(memberProfileProvider.future);
    expect(fakeItemRepository.getMyItemsCallCount, 4); // available·exchanged 2회 x 2
    expect(fakeMemberRepository.getMemberInfoCallCount, 2);
    expect(nextItems.available.single.itemId, 'member-b-item');
    expect(nextProfile.member?.memberId, 'member-b');
  });
}
