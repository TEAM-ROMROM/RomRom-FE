import 'package:romrom_fe/enums/message_type.dart';

/// 채팅 전송 본문: 종류별 필수값 확인(이미지 주소, 좌표) > /app/chat.send JSON 맵
Map<String, dynamic> buildChatSendPayload({
  required String chatRoomId,
  required String content,
  required MessageType type,
  List<String>? imageUrls,
  double? latitude,
  double? longitude,
}) {
  if (type == MessageType.image && (imageUrls == null || imageUrls.isEmpty)) {
    throw Exception('imageUrls is required for image messages');
  }
  if (type == MessageType.location && (latitude == null || longitude == null)) {
    throw Exception('latitude and longitude are required for location messages');
  }
  return {
    'chatRoomId': chatRoomId,
    'content': content,
    'type': type.name.toUpperCase(),
    if (type == MessageType.image) 'imageUrls': imageUrls,
    if (type == MessageType.location) 'latitude': latitude,
    if (type == MessageType.location) 'longitude': longitude,
  };
}
