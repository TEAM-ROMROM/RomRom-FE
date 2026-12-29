// 빠른 답장 편집 목록의 한 줄(손잡이·문구·삭제)과 시트 공용 아이콘 버튼
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_layout.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';

// 누름 영역 한 변
const double chatQuickReplyTouchTargetSize = 48;

/// 문구 한 줄: 손잡이 끌기 > 순서, 누르기 > 고치기, 휴지통 > 삭제 (낭독기는 위·아래 옮기기 동작)
class ChatQuickReplyPhraseTile extends StatefulWidget {
  // 목록 안 자리 (끌기 시작 위치)
  final int index;
  final String phrase;
  final bool isEditing;
  final VoidCallback onPressed;
  final VoidCallback onDeletePressed;
  // null: 더 옮길 자리 없음
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  const ChatQuickReplyPhraseTile({
    super.key,
    required this.index,
    required this.phrase,
    required this.isEditing,
    required this.onPressed,
    required this.onDeletePressed,
    this.onMoveUp,
    this.onMoveDown,
  });

  @override
  State<ChatQuickReplyPhraseTile> createState() => _ChatQuickReplyPhraseTileState();
}

class _ChatQuickReplyPhraseTileState extends State<ChatQuickReplyPhraseTile> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 키보드 높이 구독: 목록이 줄어들 때마다 다시 호출
    MediaQuery.viewInsetsOf(context);
    _revealIfEditing();
  }

  @override
  void didUpdateWidget(ChatQuickReplyPhraseTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isEditing) _revealIfEditing();
  }

  /// 고치는 줄이 목록 밖이면 보이게 스크롤 (배치가 끝난 뒤)
  void _revealIfEditing() {
    if (!widget.isEditing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.secondaryBlack1,
          borderRadius: BorderRadius.circular(AppLayout.cardRadius),
          border: Border.all(color: widget.isEditing ? AppColors.primaryYellow : AppColors.transparent),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: ReorderableDragStartListener(
                index: widget.index,
                child: const SizedBox(
                  width: chatQuickReplyTouchTargetSize,
                  height: chatQuickReplyTouchTargetSize,
                  child: Icon(AppIcons.dragHandle, size: 20, color: AppColors.opacity60White),
                ),
              ),
            ),
            Expanded(child: _buildPhraseText()),
            ChatQuickReplyIconButton(
              icon: AppIcons.trash,
              label: '삭제, ${widget.phrase}',
              onPressed: widget.onDeletePressed,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhraseText() {
    return Semantics(
      button: true,
      label: widget.phrase,
      onTapHint: '고치기',
      onTap: widget.onPressed,
      customSemanticsActions: {
        const CustomSemanticsAction(label: '위로 옮기기'): ?widget.onMoveUp,
        const CustomSemanticsAction(label: '아래로 옮기기'): ?widget.onMoveDown,
      },
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: chatQuickReplyTouchTargetSize),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                widget.phrase,
                style: CustomTextStyles.p2.copyWith(color: AppColors.textColorWhite, height: 1.3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 아이콘만 있는 누름 버튼 (48 누름 영역, 낭독 이름 필수, onPressed null > 비활성)
class ChatQuickReplyIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  const ChatQuickReplyIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = AppColors.opacity60White,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: AppPressable(
        onTap: onPressed,
        enabled: onPressed != null,
        scaleDown: AppPressable.scaleIcon,
        enableRipple: false,
        child: SizedBox(
          width: chatQuickReplyTouchTargetSize,
          height: chatQuickReplyTouchTargetSize,
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}
