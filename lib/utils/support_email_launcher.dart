import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_urls.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/widgets/common/common_modal.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';
import 'package:url_launcher/url_launcher.dart';

/// 고객 문의: 메일 작성 화면 열기 > 실패 시 문의 주소 복사 안내
Future<void> launchSupportEmail(BuildContext context, {required String subject}) async {
  // mailto 주소 (제목 공백은 %20, queryParameters 는 + 로 남음)
  final mailUri = Uri(
    scheme: 'mailto',
    path: AppUrls.supportEmailAddress,
    query: 'subject=${Uri.encodeComponent(subject)}',
  );
  var isLaunched = false;
  try {
    isLaunched = await launchUrl(mailUri);
  } catch (error) {
    debugPrint('[support email] launch failed : $error');
  }
  if (!isLaunched && context.mounted) await _showSupportAddress(context);
}

/// 메일 앱 없음: 주소 표시 + 복사
Future<void> _showSupportAddress(BuildContext context) async {
  await CommonModal.confirm(
    context: context,
    message: '${'메일 앱을 열 수 없어요.\n아래 주소로 문의해 주세요.'.noBreak}\n\n${AppUrls.supportEmailAddress}',
    cancelText: '닫기',
    confirmText: '주소 복사',
    icon: AppIcons.infoCircle,
    iconColor: AppColors.primaryYellow,
    confirmButtonColor: AppColors.primaryYellow,
    confirmTextColor: AppColors.textColorBlack,
    onCancel: () => Navigator.of(context, rootNavigator: true).pop(),
    onConfirm: () async {
      await Clipboard.setData(const ClipboardData(text: AppUrls.supportEmailAddress));
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      CommonSnackBar.show(context: context, message: '메일 주소를 복사했어요', type: SnackBarType.success);
    },
  );
}
