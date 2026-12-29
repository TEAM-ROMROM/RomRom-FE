import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:romrom_fe/providers/chat_input_draft_provider.dart';
import 'package:romrom_fe/providers/chat_notification_guide_provider.dart';
import 'package:romrom_fe/providers/chat_quick_replies_provider.dart';
import 'package:romrom_fe/providers/chat_recommendation_provider.dart';
import 'package:romrom_fe/providers/chat_rooms_provider.dart';
import 'package:romrom_fe/providers/coach_mark_trigger_provider.dart';
import 'package:romrom_fe/providers/current_tab_index_provider.dart';
import 'package:romrom_fe/providers/home_feed_provider.dart';
import 'package:romrom_fe/providers/item_like_provider.dart';
import 'package:romrom_fe/providers/item_search_provider.dart';
import 'package:romrom_fe/providers/keyword_alerts_provider.dart';
import 'package:romrom_fe/providers/location_verification_provider.dart';
import 'package:romrom_fe/providers/member_block_provider.dart';
import 'package:romrom_fe/providers/member_profile_provider.dart';
import 'package:romrom_fe/providers/my_items_provider.dart';
import 'package:romrom_fe/providers/notification_list_provider.dart';
import 'package:romrom_fe/providers/notification_unread_count_provider.dart';
import 'package:romrom_fe/providers/do_not_disturb_setting_provider.dart';
import 'package:romrom_fe/providers/notification_setting_provider.dart';
import 'package:romrom_fe/providers/promotion_provider.dart';
import 'package:romrom_fe/providers/received_reviews_refresh_trigger_provider.dart';
import 'package:romrom_fe/providers/recent_search_keywords_provider.dart';
import 'package:romrom_fe/providers/sent_requests_focus_trigger_provider.dart';
import 'package:romrom_fe/providers/trade_requests_provider.dart';

/// 로그인 회원별 상태를 가진 provider 목록 (세션 종료 시 전부 초기화, 새 provider는 여기에 추가)
/// repository provider는 상태 없음 > 제외
final List<ProviderOrFamily> userScopedProviders = [
  myItemsProvider,
  memberProfileProvider,
  chatRoomsProvider,
  chatRecommendationProvider,
  chatNotificationGuideProvider,
  chatInputDraftProvider,
  chatQuickRepliesProvider,
  notificationListProvider,
  notificationUnreadCountProvider,
  notificationSettingProvider,
  itemLikeProvider,
  memberBlockProvider,
  tradeRequestsProvider,
  homeFeedProvider,
  currentTabIndexProvider,
  coachMarkTriggerProvider,
  sentRequestsFocusTriggerProvider,
  promotionProvider,
  locationVerificationProvider,
  itemSearchProvider,
  recentSearchKeywordsProvider,
  // 알림 확장 (#1007)
  receivedReviewsRefreshTriggerProvider,
  doNotDisturbSettingProvider,
  // 키워드 알림 (#1020)
  keywordAlertsProvider,
];

/// 사용자 범위 provider 전부 무효화 (WidgetRef·ProviderContainer의 invalidate 전달)
void invalidateUserScopedProviders(void Function(ProviderOrFamily provider) invalidate) {
  for (final provider in userScopedProviders) {
    invalidate(provider);
  }
}
