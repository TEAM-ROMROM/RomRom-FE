/// 다음 페이지 붙이기: ID가 이미 있는 항목 제외, 기존 순서 유지
/// (offset 페이징은 그 사이 새 항목이 생기면 앞 페이지 끝 항목이 다시 옴)
List<T> appendUniqueById<T>({required List<T> current, required List<T> next, required String? Function(T) idOf}) {
  final seenIds = <String>{
    for (final element in current)
      if (idOf(element) != null) idOf(element)!,
  };
  return [
    ...current,
    for (final element in next)
      if (idOf(element) == null || seenIds.add(idOf(element)!)) element,
  ];
}
