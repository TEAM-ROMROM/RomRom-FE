# RomRom Flutter 프로젝트

Flutter 기반 중고거래 플랫폼. iOS/Android 전용 (웹 불필요).

## 절대 규칙
- 텍스트 스타일: `CustomTextStyles` 사용 (직접 TextStyle 금지)
- 색상: `AppColors` 사용 (직접 Color 코드 금지)
- 화면 이동: `context.navigateTo()` 사용 (MaterialPageRoute 금지)
- 모달/다이얼로그: `CommonModal` 사용 (AlertDialog 직접 사용 금지) → 상세: `.claude/instructions/code-style.md`
- Enum 분리: 모든 enum은 `lib/enums/` 폴더에 개별 파일로 관리
- CLI: 모든 명령어 앞에 `source ~/.zshrc &&` 필수
- Git: 사용자 허락 없이 절대 커밋 금지

## UI 패턴 규칙
- **공유 상태 갱신 (상태관리 — 필수)**: 한 화면의 액션(예: 채팅방 거래완료)이 **다른 화면이 들고 있는 목록/상태**(예: 홈 카드 덱·요청관리·마이페이지의 내 물건)에 영향을 주면, 그 화면들은 반드시 갱신되어야 한다. **공유 도메인 상태는 전부 Riverpod provider로 중앙 관리한다.** 다음 규칙을 지킨다 (이슈 #882에서 이벤트 버스·GlobalKey 교차호출을 전면 폐기하고 Riverpod로 통일).
  - **규칙 0 — 단일 소유자**: 여러 화면이 보는 도메인 데이터(내 물건 목록·회원 프로필·채팅방·알림·요청 등)는 **반드시 Riverpod provider 하나가 단일 소유**한다. 화면은 데이터를 로컬 `setState`로 들지 않고 `ref.watch(provider)`로 구독만 한다. **`MainScreen`은 `LazyIndexedStack`이라 탭은 처음 방문할 때 한 번 만들어진 뒤 계속 메모리에 생존**(홈·채팅은 시작 시 생성, `main_screen.dart`)하고 탭 전환이 `initState`를 재실행하지 않으므로, `initState` 1회 로드로 공유 데이터를 들면 **stale**해진다 — provider 구독이 이 함정을 막는다.
  - **규칙 1 — 4-레이어 표준 구조**: 모든 도메인 provider는 동일 구조. `lib/repositories/<domain>_repository.dart`(API 래핑, UI 모름) → `lib/states/<domain>_state.dart`(`@immutable` 상태 모델, `copyWith`/`==`/`hashCode`) → `lib/providers/<domain>_provider.dart`(Notifier/AsyncNotifier + Provider). repository는 plain `Provider`로 주입(`itemRepositoryProvider` 패턴, `lib/providers/item_repository_provider.dart`)해 테스트 override 가능하게 한다. 화면은 provider만 의존하고 API/repository 직접 호출 금지.
  - **규칙 2 — Notifier 종류**: 비동기 목록 로딩(서버 fetch, 로딩/에러 상태 있음)은 **`AsyncNotifier<T>`**(`AsyncValue`, `.when`으로 로딩·에러·데이터 분기). optimistic 토글(즉시 반영+실패 롤백, 로딩 UI 불필요)은 **동기 `Notifier<T>` + `_inFlight` dedup**. 예: 내 물건·프로필·채팅방·알림목록 → AsyncNotifier / 좋아요·차단·알림설정 → 동기 Notifier.
  - **규칙 3 — mutation은 notifier 메서드로만**: mutation API(등록·삭제·상태변경 등)는 화면에서 직접 호출하지 **않는다**. notifier 메서드를 호출한다(예: `ref.read(myItemsProvider.notifier).register(req)`/`.delete(id)`/`.changeStatus(req)`). notifier 내부에서 API 호출 + 상태 갱신까지 책임지며, **목록 갱신은 서버 재조회**가 원칙(클라이언트 수동 `removeWhere` 금지). 토글류는 즉시 반영 후 서버 응답으로 확정(optimistic).
  - **규칙 4 — 이벤트 버스 / GlobalKey 교차호출 금지**: 전역 이벤트 버스(`AppEventBus` 류)를 새로 만들지 않는다. 상태 전파는 provider 구독으로 한다. 한 화면이 다른 화면 메서드를 `GlobalKey.currentState.x()`로 호출하지 않는다. 화면 전환·갱신은 provider(상태) + 네비게이션(행위)으로 분리한다. (예: 코치마크는 `coachMarkTriggerProvider`로 신호, 등록 후 목록 갱신은 `myItemsProvider` 구독으로 자동.)
  - **규칙 5 — 화면은 Consumer**: 공유 상태를 쓰는 화면은 `ConsumerStatefulWidget`/`ConsumerWidget`. `ref.watch`=구독, `ref.read(...).method()`=행위, `ref.listen(provider, ...)`=변경 시 로컬 로드함수 재호출(자체 페이징/변환을 가진 화면이 외부 변경을 반영하는 표준 수단). `StreamSubscription`/수동 dispose 보일러플레이트 불필요.
  - **새 기능을 만들기 전에 "이 데이터를 누가 소유하고, 누가 구독하나"를 먼저 정한다.**
  - **새 도메인 provider 추가 레시피(repository→state→provider→화면 구독) / 현재 provider 현황 → 상세: `.claude/instructions/state-management.md`.** 설계 참고: `docs/superpowers/specs/2026-05-28-event-bus-to-riverpod-migration-design.md`

- **테스트는 50개 미만, 다섯 종류만**: 돈(홍보 보상), 이용자 데이터 삭제·이전, 로그인·토큰·개인정보 노출, 한 번 터진 큰 장애 재발 방지, 구조 규칙 한두 개. 새 기능 확인은 일회용으로 돌리고 지운다

- **API 중복 요청 방지**: 버튼/액션에서 API를 호출할 때 진행 중인 요청을 추적한다. 항목별 액션(목록 행·타입별 토글 등)은 `Set<T> _pendingRequests` 패턴(요청 시작 시 Set에 추가, `finally`에서 제거, 이미 Set에 있으면 early return), 단일 버튼 액션은 `bool` 가드(`_isSubmitting` 등)를 써도 된다. 가드 해제는 반드시 `finally`에서 한다.

- **iPad/대형기기 대응 (필수)**: 디자인 기준은 iPhone (393x852)이지만, iPad에서도 정상 동작해야 함.
  - **태블릿 여부 판별**: `lib/utils/device_type.dart`의 `isTablet` 전역 변수 사용. `MediaQuery.of(context).size.width > 600`을 직접 쓰지 말 것. `main.dart` 시작 시 `initDeviceType(context)`로 초기화되므로 앱 어디서든 `isTablet`으로 참조 가능
    ```dart
    // ✅ 올바른 사용
    import 'package:romrom_fe/utils/device_type.dart';
    final height = isTablet ? 88.0 : 64.0;

    // ❌ 금지
    final isTablet = MediaQuery.of(context).size.width > 600; // 매번 계산 금지
    ```
  - `SizedBox(height: N.h)` 같은 **고정 높이 컨테이너 안에 여러 위젯을 넣지 말 것** → overflow 발생. 대신 `IntrinsicHeight` 또는 고정 높이 제거
  - 이미지/정사각형 요소는 `height: N.h` 대신 **`height: N.w`** 사용 (너비 기준이 더 안전)
  - 위치 권한 거부 등 실패 케이스에서 **반드시 폴백 처리** (서울시청 좌표 등). `_currentPosition == null`인 채로 로딩 화면 유지 금지
  - `ScreenUtil` 설정: `minTextAdapt: true`, `splitScreenMode: true` 유지 필수
  - **모달/다이얼로그는 고정 픽셀값 사용** (`.w` `.h` 금지). 모달은 화면 크기에 비례하면 iPad에서 너무 커짐. `width: 312`, `height: 44` 같이 고정값 사용
  - **고정 높이 + 내부 Column 조합 금지**: `Container(height: N)` 안에 `Column`을 넣으면 내부 콘텐츠가 고정 높이를 초과할 때 overflow 발생. 대신 `Column(mainAxisSize: MainAxisSize.min)`으로 콘텐츠 크기에 맞게 자동 조절할 것
  - **`height: N.h` + `padding: vertical: N.h` 조합 절대 금지**: iPad에서 height와 padding 모두 1.6배로 커지면, padding만으로 height를 초과해 내용이 잘리거나 overflow 발생. 해결: `height` 제거 후 `const EdgeInsets.symmetric(vertical: 고정px)`만 사용. 컨테이너가 콘텐츠 크기에 맞게 자동 조절됨
    ```dart
    // ❌ 금지
    Container(height: 82.h, padding: EdgeInsets.symmetric(vertical: 16.h), child: ...)
    // ✅ 올바른
    Container(padding: const EdgeInsets.symmetric(vertical: 16), child: ...)
    ```
  - **시스템 UI 패딩 처리**: 하단 네비게이션바 등 시스템 영역과 맞닿는 위젯은 `height` 고정 대신 `MediaQuery.of(context).padding.bottom`을 `SizedBox`로 별도 처리. Android는 `padding.bottom=0`이 일반적이므로 iOS/Android 분기 처리 필요

```dart
// ✅ 올바른 예시
final Set<NotificationType> _pendingMuteRequests = {};

Future<void> _onToggle(NotificationType type) async {
  if (_pendingMuteRequests.contains(type)) return; // 중복 클릭 무시
  setState(() => _pendingMuteRequests.add(type));
  try {
    await api.call();
    setState(() { /* 상태 업데이트 */ });
  } finally {
    if (mounted) setState(() => _pendingMuteRequests.remove(type));
  }
}
```

## 모듈별 상세 가이드
| 작업 | 참조 파일 |
|------|----------|
| 상태관리 (Riverpod 중앙화, 공유 상태 갱신) | `.claude/instructions/state-management.md` |
| 코드 스타일 & 예시 | `.claude/instructions/code-style.md` |
| 빌드, 린트, 포매팅 | `.claude/instructions/build-lint.md` |
| 프로젝트 구조 | `.claude/instructions/project-structure.md` |
| Git & 커밋 규칙 | `.claude/instructions/git-rules.md` |
| 코드 수정 후 자동 프로세스 | `.claude/instructions/auto-process.md` |

## Pre-commit Hook (lefthook)
커밋 시 포맷 체크, 푸시 시 린트 분석이 자동 실행되며 실패하면 차단된다. 설치·작동 방식·수동 스크립트(`tool/*.sh`) → `.claude/instructions/git-rules.md`

## 주요 참고 파일
- `.claude/instructions/code-style.md` - 필수 참고
- `lib/models/app_theme.dart` - 텍스트 스타일 정의
- `lib/models/app_colors.dart` - 색상 상수 정의
- `lib/widgets/common/common_modal.dart` - 공통 모달 위젯
- `docs/architecture/rules/` - 코드 규칙(`.rule`)과 동결 목록(`.allow`, 줄 추가 금지). `flutter test test/architecture` 로 판정 (CI 에서는 돌지 않음)

## 표준 작업 Flow (AgenticFlow)

이슈 기반 작업 시 **무조건 이 순서**를 따른다. 관련 issue: [#836](https://github.com/TEAM-ROMROM/RomRom-FE/issues/836)

### Phase 1 — 이슈 + 워크트리
- **신규 이슈**: `/pro-github` (이슈 작성·등록·브랜치명 계산) 후 worktree가 필요하면 `/pro-init-worktree`
- **이슈 이미 있고 브랜치만 분리**: `/pro-init-worktree`
- **긴급 버그 등 신속 대응 케이스**: worktree 생성 생략 가능 (main 또는 메인 작업 디렉터리에서 바로 진행)

### Phase 2 — 설계 (무조건 superpowers)
- `/superpowers:brainstorming` — 요구사항 명확화 → 디자인 → spec 문서 작성
- `/superpowers:writing-plans` — plan 문서 작성 (Task 단위로 분해)

### Phase 3 — 구현
- `/superpowers:subagent-driven-development` — Task별 implementer + spec reviewer + quality reviewer 디스패치

### Phase 4 — Commit + PR
- `/pro-commit` — 사용자 승인 후 commit. push는 사용자 명시 요청 시
- `/pro-github` — PR 생성

### Phase 5 — 빌드 + QA
- `/pro-github` — 이슈에 `@suh-lab build app` 댓글 추가 (iOS만 `build ios`, Android만 `build android`). 이슈에 브랜치 안내 댓글이 없으면 PR에 댓글
- `/pro-testcase` — 테스트케이스 MD 작성
- `/pro-github` — 테스트케이스 이슈 댓글로 게시

### Phase 6 — main 머지 후 배포
- `/pro-changelog-deploy` — main push + deploy PR 생성 + 릴리스 노트 작성 + automerge

### ⛔ 출시노트(릴리스 노트) 규칙 — 스토어 고정 문구 + CHANGELOG 전체 (#988)
> **배경**: `deploy`는 iOS App Store + Android Play Store 심사로 이어진다(이슈 #930·#931). 스토어 문구는 심사 제출물이고 Play는 500자 한도가 있어, elum·passQL과 같은 projectops 템플릿 방식으로 **스토어에는 고정 문구, 프로젝트 CHANGELOG에는 전체 내용**을 쓴다.

- **스토어 문구**: `ROMROM-IOS-TESTFLIGHT.yaml`·`ROMROM-ANDROID-PLAYSTORE-CICD.yaml` env `STORE_WHATS_NEW_OVERRIDE`("Improved app stability and usability.") — 출시 모드(iOS `appstore_prepare`·`appstore_submit`, Android `store_prepare`·`store_submit`)에서만 적용. 두 파일을 함께 바꾼다. iOS는 수동 실행 입력 `whats_new_override`로 그 실행만 다른 문구 가능
- **CHANGELOG·GitHub 릴리스·TestFlight 'What to Test'·Firebase 테스터 노트**: `/pro-changelog-deploy`가 만든 전체 릴리스 노트 그대로 (TestFlight 3800바이트, 고정 문구가 꺼진 Play 480자는 `truncate_release_notes.sh`로 자동 절단)
- **CHANGELOG 릴리스 노트 작성 원칙**(사용자에게 보이는 문서라 유지): CICD·빌드·워크플로우·테스트·리팩터링·문서·의존성 등 사용자가 체감 못 하는 내부 변경 제외, 기술 prefix·내부 구현 용어 금지, 일반 사용자 관점으로 작성
- **deploy 전 사용자 확인**: 스토어 문구가 고정이라 릴리스 노트는 매번 승인받지 않아도 된다. 고정 문구를 바꾸거나 `whats_new_override`를 쓸 때만 문안을 보여주고 승인받는다

### 절대 규칙 — Skill 우회 금지
- **GitHub 작업** (이슈/PR/댓글) → 무조건 `/pro-github` 거치기. `gh`/`curl`/`Invoke-RestMethod` 직접 호출 금지
- **Commit** → 무조건 `/pro-commit` 거치기. `git commit` 직접 호출 금지
- **설계/구현** → 무조건 superpowers 3-skill 체인 (`brainstorming` → `writing-plans` → `subagent-driven-development`) 거치기. 바로 코드 작성 금지

### 본 flow 미적용 예외
- 단순 typo 수정 / 1줄 변경 같은 trivial fix는 brainstorming/plan 생략 가능. 단 commit/push/PR/댓글은 skill 거치기
- 긴급 버그는 worktree 생성 생략 가능
- **메타성 / 문서성 변경** (CLAUDE.md, 리포트, plan/spec md, commands·skill 정리, 문서 오타 수정 등 앱 동작 영향 없는 변경)은 **Phase 5 생략** — `@suh-lab build app` 댓글 불필요, 테스트케이스 작성 불필요. Phase 4 commit/PR까지만 처리

## Git 커밋 규칙

### ⛔ 절대 자동 커밋 금지 (가장 중요한 규칙)
- **Claude는 절대로, 어떤 상황에서도, 어떤 스킬/워크플로우를 따르더라도 사용자 명시적 허락 없이 `git commit`을 실행하지 않는다**
- **`git add`도 사용자 확인 없이 절대 실행 금지**
- 코드 수정 후 반드시 사용자가 diff를 확인할 수 있도록 대기한다
- 커밋은 사용자가 명시적으로 "커밋해줘"라고 요청했을 때만 수행한다
- 스킬(skill)이 커밋을 지시하더라도 이 규칙이 우선한다
- 서브에이전트(subagent)에게도 커밋하지 말라고 명시적으로 지시한다

## Claude 자동 처리 규칙

모든 코드 수정 후 `source ~/.zshrc && dart format --line-length=120 .` > `source ~/.zshrc && flutter analyze` 순서로 실행하고, 에러는 수정 후 재실행한다. 둘 다 통과해야 작업 완료이며 lefthook 통과까지 확인한다. 상세 → `.claude/instructions/auto-process.md`
