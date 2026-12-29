// 빠른 답장 편집 시트: 문구 목록(끌어서 순서, 눌러서 고치기, 삭제) + 입력 줄 + 기본값 되돌리기, 바꾸면 바로 저장
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/icons/app_icons.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_layout.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/models/chat_quick_replies.dart';
import 'package:romrom_fe/providers/chat_quick_replies_provider.dart';
import 'package:romrom_fe/utils/chat_quick_reply_rules.dart';
import 'package:romrom_fe/utils/common_utils.dart';
import 'package:romrom_fe/widgets/common/app_pressable.dart';
import 'package:romrom_fe/widgets/common/app_sheet_handle.dart';
import 'package:romrom_fe/widgets/chat_room/chat_quick_reply_phrase_tile.dart';

/// 빠른 답장 편집 시트 열기 (닫힐 때 완료)
Future<void> showChatQuickReplyEditSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.transparent,
    builder: (sheetContext) => const _ChatQuickReplyEditSheet(),
  );
}

class _ChatQuickReplyEditSheet extends ConsumerStatefulWidget {
  const _ChatQuickReplyEditSheet();

  @override
  ConsumerState<_ChatQuickReplyEditSheet> createState() => _ChatQuickReplyEditSheetState();
}

class _ChatQuickReplyEditSheetState extends ConsumerState<_ChatQuickReplyEditSheet> {
  final TextEditingController _phraseController = TextEditingController();
  final FocusNode _phraseFocusNode = FocusNode();
  // 고치는 중인 문구 (null: 새로 추가)
  String? _editingPhrase;

  ChatQuickRepliesNotifier get _notifier => ref.read(chatQuickRepliesProvider.notifier);

  @override
  void dispose() {
    _phraseController.dispose();
    _phraseFocusNode.dispose();
    super.dispose();
  }

  void _startEditing(String phrase) {
    setState(() => _editingPhrase = phrase);
    _phraseController.value = TextEditingValue(
      text: phrase,
      selection: TextSelection.collapsed(offset: phrase.length),
    );
    _phraseFocusNode.requestFocus();
  }

  void _finishEditing() {
    setState(() => _editingPhrase = null);
    _phraseController.clear();
  }

  void _onSavePressed(List<String> phrases) {
    if (!canSaveQuickReply(phrases, _phraseController.text, editingPhrase: _editingPhrase)) return;
    _notifier.save(_phraseController.text, editingPhrase: _editingPhrase);
    _finishEditing();
  }

  void _onDeletePressed(String phrase) {
    if (phrase == _editingPhrase) _finishEditing();
    _notifier.remove(phrase);
  }

  Future<void> _onRestorePressed() async {
    final isConfirmed = await context.showDeleteDialog(
      title: '',
      description: '기본 문구로 되돌릴까요?\n직접 만든 문구는 지워져요.',
      confirmText: '되돌리기',
    );
    if (isConfirmed != true || !mounted) return;
    _finishEditing();
    await _notifier.restoreDefaults();
  }

  @override
  Widget build(BuildContext context) {
    final phrases = ref.watch(chatQuickRepliesProvider).valueOrNull ?? const <String>[];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.primaryBlack,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppLayout.sheetRadius)),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 12, 16.w, 8 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppSheetHandle(),
            const SizedBox(height: 16),
            _buildTitleRow(phrases.length),
            const SizedBox(height: 12),
            // 남는 높이 안에서만 목록 스크롤 > 입력 줄은 키보드 위에 고정
            Flexible(child: phrases.isEmpty ? _buildEmptyNotice() : _buildPhraseList(phrases)),
            const SizedBox(height: 4),
            _buildInputRow(phrases),
            _buildRestoreButton(phrases),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleRow(int phraseCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text('빠른 답장', style: CustomTextStyles.h3.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
          Text(
            '$phraseCount/$maximumChatQuickReplyCount',
            semanticsLabel: '$maximumChatQuickReplyCount개 중 $phraseCount개',
            style: CustomTextStyles.p2.copyWith(color: AppColors.opacity60White),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyNotice() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Text(
        '저장한 문구가 없어요',
        textAlign: TextAlign.center,
        style: CustomTextStyles.p2.copyWith(color: AppColors.opacity60White),
      ),
    );
  }

  // Material ReorderableListView의 낭독 동작은 영어 고정 > 기본 목록에 한국어 동작을 직접 붙임
  Widget _buildPhraseList(List<String> phrases) {
    return CustomScrollView(
      shrinkWrap: true,
      // 키보드가 한 번에 올라와도 고치는 줄이 남아 있게 전체를 만들어 둠 (최대 10줄)
      cacheExtent: 2000,
      slivers: [
        SliverReorderableList(
          itemCount: phrases.length,
          // 뺀 자리 기준 위치로 보정
          onReorder: (oldIndex, newIndex) => _notifier.move(oldIndex, newIndex > oldIndex ? newIndex - 1 : newIndex),
          proxyDecorator: (child, index, animation) => Material(color: AppColors.transparent, child: child),
          itemBuilder: (context, index) => ChatQuickReplyPhraseTile(
            key: ValueKey(phrases[index]),
            index: index,
            phrase: phrases[index],
            isEditing: phrases[index] == _editingPhrase,
            onPressed: () => _startEditing(phrases[index]),
            onDeletePressed: () => _onDeletePressed(phrases[index]),
            onMoveUp: index > 0 ? () => _notifier.move(index, index - 1) : null,
            onMoveDown: index < phrases.length - 1 ? () => _notifier.move(index, index + 1) : null,
          ),
        ),
      ],
    );
  }

  /// 추가·고치기 입력 줄 (고치는 중: 취소 버튼, 저장 불가 이유는 입력칸 아래)
  Widget _buildInputRow(List<String> phrases) {
    final isEditing = _editingPhrase != null;
    final isFull = !isEditing && phrases.length >= maximumChatQuickReplyCount;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isEditing) ChatQuickReplyIconButton(icon: Icons.close, label: '고치기 취소', onPressed: _finishEditing),
        Expanded(child: _buildPhraseField(phrases, isFull: isFull)),
        const SizedBox(width: 4),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _phraseController,
          builder: (context, value, child) {
            final canSave = canSaveQuickReply(phrases, value.text, editingPhrase: _editingPhrase);
            return ChatQuickReplyIconButton(
              icon: isEditing ? Icons.check : AppIcons.addItemPlus,
              label: isEditing ? '고친 문구 저장' : '문구 추가',
              onPressed: canSave ? () => _onSavePressed(phrases) : null,
              color: canSave ? AppColors.primaryYellow : AppColors.opacity30White,
            );
          },
        ),
      ],
    );
  }

  Widget _buildPhraseField(List<String> phrases, {required bool isFull}) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _phraseController,
      builder: (context, value, child) => TextField(
        controller: _phraseController,
        focusNode: _phraseFocusNode,
        enabled: !isFull,
        maxLength: maximumChatQuickReplyLength,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _onSavePressed(phrases),
        style: CustomTextStyles.p2.copyWith(color: AppColors.textColorWhite),
        cursorColor: AppColors.primaryYellow,
        decoration: InputDecoration(
          hintText: isFull ? '$maximumChatQuickReplyCount개까지 저장해요' : '자주 쓰는 말',
          hintStyle: CustomTextStyles.p2.copyWith(color: AppColors.opacity50White),
          errorText: isDuplicateQuickReply(phrases, value.text, editingPhrase: _editingPhrase) ? '이미 있는 문구예요' : null,
          errorStyle: CustomTextStyles.p3.copyWith(color: AppColors.warningRed),
          counterStyle: CustomTextStyles.p3.copyWith(color: AppColors.opacity50White),
          filled: true,
          fillColor: AppColors.opacity10White,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppLayout.cardRadius),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  /// 기본 문구와 같으면 되돌릴 것이 없어 숨김
  Widget _buildRestoreButton(List<String> phrases) {
    final isDefault = phrases.join('\n') == defaultChatQuickReplyPhrases.join('\n');
    if (isDefault) return const SizedBox.shrink();
    return Semantics(
      button: true,
      child: AppPressable(
        onTap: _onRestorePressed,
        enableRipple: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: chatQuickReplyTouchTargetSize),
          child: Center(
            heightFactor: 1,
            child: Text('기본 문구로 되돌리기', style: CustomTextStyles.p2.copyWith(color: AppColors.opacity60White)),
          ),
        ),
      ),
    );
  }
}
