import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:romrom_fe/enums/navigation_types.dart';
import 'package:romrom_fe/enums/login_platforms.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/exceptions/account_suspended_exception.dart';
import 'package:romrom_fe/exceptions/email_already_registered_exception.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/models/user_info.dart';
import 'package:romrom_fe/providers/auth_repository_provider.dart';
import 'package:romrom_fe/screens/account_suspended_screen.dart';
import 'package:romrom_fe/screens/main_screen.dart';
import 'package:romrom_fe/screens/onboarding/onboarding_flow_screen.dart';
import 'package:romrom_fe/services/firebase_service.dart';
import 'package:romrom_fe/services/api_client.dart';
import 'package:romrom_fe/services/apple_auth_service.dart';
import 'package:romrom_fe/services/google_auth_service.dart';
import 'package:romrom_fe/services/kakao_auth_service.dart';
import 'package:romrom_fe/services/login_attempt_gate.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/utils/deep_link_router.dart';
import 'package:romrom_fe/utils/user_session_lifecycle.dart';
import 'package:romrom_fe/widgets/common/common_modal.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';
import 'package:romrom_fe/widgets/common/loading_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:romrom_fe/utils/log_masking.dart';

/// 로그인 버튼
class LoginButton extends ConsumerStatefulWidget {
  const LoginButton({super.key, required this.platform});

  final LoginPlatforms platform;

  @override
  ConsumerState<LoginButton> createState() => _LoginButtonState();
}

class _LoginButtonState extends ConsumerState<LoginButton> {
  final KakaoAuthService kakaoAuthService = KakaoAuthService();
  final GoogleAuthService googleAuthService = GoogleAuthService();
  final AppleAuthService appleAuthService = AppleAuthService();

  // 버튼 3개 공용 (한 버튼의 늦은 결과와 다른 버튼의 새 시도가 겹치지 않게)
  static final LoginAttemptGate _attemptGate = LoginAttemptGate();
  static DialogRoute<void>? _loadingRoute;

  /// 전체화면 로딩 잠금 (이미 떠 있으면 유지)
  void _showLoading() {
    if (!mounted || (_loadingRoute?.isActive ?? false)) return;
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.opacity50Black,
      builder: (_) => const PopScope(canPop: false, child: Center(child: CommonLoadingIndicator())),
    );
    _loadingRoute = route;
    Navigator.of(context, rootNavigator: true).push(route);
  }

  /// 로딩 잠금만 제거 (위에 다른 화면이 있어도 그 화면은 유지)
  void _hideLoading() {
    final route = _loadingRoute;
    _loadingRoute = null;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  /// 이 시도의 결과를 반영할 때만 로딩을 닫고 true
  bool _hideLoadingFor(LoginAttempt attempt) {
    if (!_attemptGate.shouldHandle(attempt)) return false;
    _hideLoading();
    return true;
  }

  Future<void> handleLogin(BuildContext context) async {
    final attempt = _attemptGate.start();
    if (attempt == null) return; // 이미 로그인 중이면 무시
    // 첫 await 전 캡처 (로그인 중 화면 종료 대비)
    final authRepository = ref.read(authRepositoryProvider);
    ApiClient.resetSuspendedFlag(); // 재로그인 시 제재 플래그 리셋
    _attemptGate.onClaimed = _showLoading; // 늦게 온 결과도 후처리 동안 잠금
    _showLoading();

    // 결과 없이 앱으로 돌아오면 잠금 해제 (시도는 살아 있어 늦은 성공은 처리)
    final returnWatcher = LoginReturnWatcher(
      onReturnedWithoutResult: () {
        if (_attemptGate.release(attempt)) _hideLoading();
      },
    );
    var isSuccess = false;

    try {
      switch (widget.platform) {
        case LoginPlatforms.kakao:
          isSuccess = await kakaoAuthService.loginWithKakao(context, attempt: attempt);
          break;
        case LoginPlatforms.apple:
          isSuccess = await appleAuthService.logInWithApple(attempt: attempt);
          break;
        case LoginPlatforms.google:
          isSuccess = await googleAuthService.logInWithGoogle(attempt: attempt);
          break;
      }

      // 밀려난 시도 제외, 로딩 닫기 (화면이 사라진 경우 포함: 로딩 창은 루트에 남음)
      if (!_hideLoadingFor(attempt) || !mounted) return;

      if (isSuccess) {
        var userInfo = UserInfo();
        await userInfo.getUserInfo();

        final prefs = await SharedPreferences.getInstance();

        if (userInfo.isFirstLogin == true) {
          await prefs.setBool('isFirstMainScreen', true);
          await prefs.setBool('dontShowCoachMark', false);
        } else {
          if (!prefs.containsKey('isFirstMainScreen')) {
            await prefs.setBool('isFirstMainScreen', false);
          }
        }

        Widget nextScreen;
        if (userInfo.needsOnboarding) {
          nextScreen = OnboardingFlowScreen(initialStep: userInfo.nextOnboardingStep);
        } else {
          await authRepository.fetchAndSaveMemberInfo();
          // 기존 회원 로그인: FCM 토큰 저장
          await FirebaseService().handleFcmToken();
          nextScreen = const MainScreen();
        }

        if (context.mounted) {
          startUserSession(
            invalidate: ref.invalidate,
            navigateToSessionScreen: () =>
                context.navigateTo(screen: nextScreen, type: NavigationTypes.pushReplacement),
          );
          // 로그인 전 받은 링크 > 메인 진입 후 열기 (온보딩이면 완료 시점까지 보관)
          if (nextScreen is MainScreen) RomRomDeepLinkRouter.onMainScreenEntered();
        }
      }
    } on AccountSuspendedException catch (e) {
      // 정지된 계정: 로딩 닫고 제재 안내 화면으로 이동
      if (!_hideLoadingFor(attempt)) return;
      if (context.mounted) {
        context.navigateTo(
          screen: AccountSuspendedScreen(suspendReason: e.suspendReason, suspendedUntil: e.suspendedUntil),
          type: NavigationTypes.pushReplacement,
        );
      }
    } on EmailAlreadyRegisteredException catch (e) {
      // 이메일 중복 가입: 로딩 닫고 기존 가입 플랫폼 안내 모달 표시
      if (!_hideLoadingFor(attempt)) return;
      if (context.mounted) {
        await CommonModal.error(
          context: context,
          message: '이미 ${e.displayPlatformName} 계정으로\n가입된 이메일입니다.\n해당 계정으로 로그인해주세요.',
          onConfirm: () => Navigator.of(context).pop(),
        );
      }
    } catch (e) {
      debugPrint("로그인 처리 중 오류: ${LogMasking.describeErrorForLog(e)}");
      if (!_hideLoadingFor(attempt)) return;
      if (context.mounted) {
        CommonSnackBar.show(context: context, message: '로그인에 실패했습니다. 다시 시도해 주세요.', type: SnackBarType.error);
      }
    } finally {
      returnWatcher.dispose();
      _attemptGate.finish(attempt, isSuccess: isSuccess);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      scaleDown: AppPressable.scaleButton,
      enableRipple: false,
      onTap: () async {
        await handleLogin(context);
      },
      child: Material(
        color: widget.platform.backgroundColor,
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          width: double.infinity,
          height: 56.h,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 70.w,
                child: SvgPicture.asset(
                  widget.platform.iconPath,
                  width: 22.h,
                  height: 22.h,
                  placeholderBuilder: (context) => Icon(Icons.error, size: 24.sp, color: AppColors.warningRed),
                ),
              ),
              Center(
                child: Text(
                  widget.platform.displayText,
                  style: CustomTextStyles.p2.copyWith(color: widget.platform.textColor, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
