import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/widgets/common/bottom_action_padding.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/enums/item_categories.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/providers/member_profile_provider.dart';
import 'package:romrom_fe/utils/error_utils.dart';
import 'package:romrom_fe/widgets/common/category_chip.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';
import 'package:romrom_fe/widgets/common/completion_button.dart';
import 'package:romrom_fe/widgets/common/empty_state_view.dart';
import 'package:romrom_fe/widgets/common/loading_indicator.dart';
import 'package:romrom_fe/widgets/common_app_bar.dart';

/// 선호 카테고리 설정 화면
class MyCategorySettingsScreen extends ConsumerStatefulWidget {
  const MyCategorySettingsScreen({super.key});

  @override
  ConsumerState<MyCategorySettingsScreen> createState() => _MyCategorySettingsScreenState();
}

class _MyCategorySettingsScreenState extends ConsumerState<MyCategorySettingsScreen> {
  final List<int> selectedCategories = [];
  bool _isLoading = true;
  // 기존 선호 불러오기 실패 (빈 선택으로 저장해 기존 선호를 덮어쓰지 않게 > 에러 뷰, 저장 버튼 없음)
  bool _hasLoadError = false;
  bool _isSaving = false;

  bool get isSelectedCategories => selectedCategories.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadPreferredCategories();
  }

  /// 기존 선호 카테고리 로드: 로딩 > 성공(응답 비어도) 시 선택 반영, 실패 시 에러 뷰
  Future<void> _loadPreferredCategories() async {
    setState(() {
      _isLoading = true;
      _hasLoadError = false;
    });
    try {
      final memberProfile = await ref.read(memberProfileProvider.notifier).fetchLatest();
      final categories = memberProfile.itemCategories ?? const [];
      if (!mounted) return;
      setState(() {
        selectedCategories.clear();
        for (final category in categories) {
          if (category.itemCategory != null) {
            final itemCategory = ItemCategories.fromServerName(category.itemCategory);
            if (itemCategory == null) {
              debugPrint('카테고리 변환 실패: ${category.itemCategory}');
            } else {
              selectedCategories.add(itemCategory.id);
            }
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('선호 카테고리 로드 실패: $e');
      if (mounted) {
        setState(() {
          _hasLoadError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: CommonAppBar(title: '선호 카테고리 설정', showBottomBorder: true, onBackPressed: () => Navigator.pop(context)),
      body: _isLoading
          ? const Center(child: CommonLoadingIndicator())
          : _hasLoadError
          ? EmptyStateView.error(centerText: '선호 카테고리를 불러오지 못했어요', onRetry: _loadPreferredCategories)
          : Stack(
              children: [
                Padding(
                  padding: EdgeInsets.only(right: 24.0.w, left: 24.0.w, top: 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 1.h),
                      // 카테고리 칩 표시
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(bottom: 180.h + MediaQuery.of(context).padding.bottom),
                          child: _buildCategoryChips(context),
                        ),
                      ),
                    ],
                  ),
                ),

                // 하단 그라데이션 (버튼 뒤에 깔리도록 먼저 그림)
                Positioned(
                  bottom: 0,
                  left: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: 161.h,
                      width: MediaQuery.of(context).size.width,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, 1],
                          colors: [AppColors.primaryBlack.withValues(alpha: 0.0), AppColors.primaryBlack],
                        ),
                      ),
                    ),
                  ),
                ),

                // 저장하기 버튼
                Positioned(
                  left: 24.0.w,
                  right: 24.0.w,
                  bottom: BottomActionPadding.insetOf(context),
                  child: Center(
                    child: CompletionButton(
                      isEnabled: isSelectedCategories,
                      isLoading: _isSaving,
                      enabledOnPressed: () async {
                        if (_isSaving) return;
                        setState(() => _isSaving = true);
                        try {
                          final isSuccess = await ref
                              .read(memberProfileProvider.notifier)
                              .savePreferredCategories(selectedCategories);
                          if (!mounted) return;
                          if (isSuccess) {
                            CommonSnackBar.show(
                              context: context,
                              message: '선호 카테고리가 저장되었습니다',
                              type: SnackBarType.success,
                            );
                            Navigator.pop(context);
                          } else {
                            CommonSnackBar.show(
                              context: context,
                              message: '카테고리 저장에 실패했습니다. 잠시 후 다시 시도해주세요.',
                              type: SnackBarType.error,
                            );
                          }
                        } catch (e) {
                          debugPrint('선호 카테고리 저장 실패: $e');
                          if (mounted) {
                            CommonSnackBar.show(
                              context: context,
                              message: ErrorUtils.getErrorMessage(e),
                              type: SnackBarType.error,
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isSaving = false);
                          }
                        }
                      },
                      buttonText: '저장하기',
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCategoryChips(BuildContext context) {
    return Wrap(
      spacing: 8.0.w,
      runSpacing: 12.0.h,
      children: ItemCategories.values.map((category) => _buildCategoryChip(context, category)).toList(),
    );
  }

  Widget _buildCategoryChip(BuildContext context, ItemCategories category) {
    return CategoryChip(
      label: category.label,
      isSelected: selectedCategories.contains(category.id),
      onTap: () => _toggleCategorySelection(category.id, !selectedCategories.contains(category.id)),
      iconPath: category.iconPath,
    );
  }

  void _toggleCategorySelection(int categoryId, bool isSelected) {
    setState(() {
      if (isSelected) {
        selectedCategories.add(categoryId);
      } else {
        selectedCategories.remove(categoryId);
      }
      debugPrint('선택 카테고리: $selectedCategories');
    });
  }
}
