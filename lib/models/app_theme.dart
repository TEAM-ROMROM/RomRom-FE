import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/enums/font_family.dart';
import 'package:romrom_fe/models/app_colors.dart';

/// 앱 전체의 테마를 관리하는 클래스
class AppTheme {
  /// 앱의 기본 테마 설정
  /// 어두운 배경 화면의 시스템 바: 밝은 상태바 글자 (statusBarBrightness 는 iOS 용)
  static const SystemUiOverlayStyle darkScreenOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.primaryBlack,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData get defaultTheme {
    return ThemeData(
      appBarTheme: const AppBarTheme(systemOverlayStyle: darkScreenOverlayStyle),
      scaffoldBackgroundColor: AppColors.primaryBlack, // 앱 전체 기본 배경 색상
      useMaterial3: true,
      fontFamily: FontFamily.pretendard.fontName, // 기본 글씨체 : `Pretendard`
    );
  }

  static CustomTextStyles get textStyles => CustomTextStyles();
}

/// 커스텀 텍스트 스타일 (Figma 디자인)
class CustomTextStyles {
  // RichText·AnimatedDefaultTextStyle 은 테마 글꼴을 물려받지 않음
  static final String _fontFamilyName = FontFamily.pretendard.fontName;

  /// h1 : 24px, semibold
  static TextStyle h1 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w600,
    fontSize: 24.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// h2 : 20px, medium
  static TextStyle h2 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w500,
    fontSize: 20.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// h3 : 18px, medium
  static TextStyle h3 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w500,
    fontSize: 18.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// p1 : 16px, bold
  static TextStyle p1 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w700,
    fontSize: 16.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// p2 : 14px, medium
  static TextStyle p2 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w500,
    fontSize: 14.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// p3 : 12px, semi-bold
  static TextStyle p3 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w600,
    fontSize: 12.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// p4 : 10px, regular
  static TextStyle p4 = TextStyle(
    fontFamily: _fontFamilyName,
    fontWeight: FontWeight.w400,
    fontSize: 10.sp,
    height: 1,
    letterSpacing: 0.sp,
    color: AppColors.textColorWhite,
  );

  /// debug 패널 기본 스타일 : 12px 고정 픽셀 (디버그 오버레이는 화면 스케일 무관하게 고정 크기 사용)
  static TextStyle debugBase = const TextStyle(fontWeight: FontWeight.w400, fontSize: 12, color: Colors.white);
}
