// 지도 위 주소 조회 실패 안내: 오류 문구 + 다시 시도 (위치 선택 화면 공용)
import 'package:flutter/material.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/widgets/common/loading_indicator.dart';

class AddressLookupFailureNotice extends StatefulWidget {
  final Future<void> Function() onRetry;

  const AddressLookupFailureNotice({super.key, required this.onRetry});

  @override
  State<AddressLookupFailureNotice> createState() => _AddressLookupFailureNoticeState();
}

class _AddressLookupFailureNoticeState extends State<AddressLookupFailureNotice> {
  // 한 줄 문구
  static const String _message = '주소를 불러오지 못했어요';
  // 버튼 터치 영역, 다시 조회 중 표시 크기
  static const double _touchSize = 44;
  static const double _spinnerSize = 18;

  bool _isRetrying = false;

  Future<void> _retry() async {
    setState(() => _isRetrying = true);
    try {
      await widget.onRetry();
    } finally {
      // (성공·실패 공통)
      if (mounted) setState(() => _isRetrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // 높이 고정: 더 높아지면 위의 현재 위치 버튼과 겹침
      height: _touchSize,
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(color: AppColors.opacity80Black, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CustomTextStyles.p2.copyWith(color: AppColors.textColorWhite),
            ),
          ),
          TextButton(
            onPressed: _isRetrying ? null : _retry,
            style: TextButton.styleFrom(
              minimumSize: const Size(_touchSize, _touchSize),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: _isRetrying
                ? const SizedBox.square(dimension: _spinnerSize, child: CommonLoadingIndicator())
                : Text(
                    '다시 시도',
                    style: CustomTextStyles.p2.copyWith(color: AppColors.primaryYellow, fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
    );
  }
}
