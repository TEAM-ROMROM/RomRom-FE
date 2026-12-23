/// 알림 설정 타입
enum NotificationSettingType { marketing, activity, chat, content, transaction }

/// 알림 설정 타입 확장
extension NotificationSettingTypeExtension on NotificationSettingType {
  /// 설정 제목
  String get title {
    switch (this) {
      case NotificationSettingType.marketing:
        return '마케팅 수신 동의';
      case NotificationSettingType.activity:
        return '활동 알림';
      case NotificationSettingType.chat:
        return '채팅 알림';
      case NotificationSettingType.content:
        return '콘텐츠 알림';
      case NotificationSettingType.transaction:
        return '교환 알림';
    }
  }

  /// 설정 설명
  String get description {
    switch (this) {
      case NotificationSettingType.marketing:
        return '이벤트, 혜택 등 광고성 정보 수신';
      case NotificationSettingType.activity:
        return '내 물품 좋아요, 받은 후기 알림';
      case NotificationSettingType.chat:
        return '메시지 도착 시 실시간 알림';
      case NotificationSettingType.content:
        return '공지사항 등 롬롬 소식 알림';
      case NotificationSettingType.transaction:
        return '교환 요청·수락·거절·완료 알림';
    }
  }
}
