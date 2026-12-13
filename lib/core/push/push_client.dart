class PushMessage {
  const PushMessage({required this.type, this.id});

  final String type;
  final int? id;

  static PushMessage? fromData(Map<String, Object?> data) {
    final type = data['type'];
    if (type is! String || type.isEmpty) return null;
    final rawId = data['id'];
    final id = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    return PushMessage(type: type, id: id);
  }

  String toPayload() => id == null ? type : '$type:$id';

  static PushMessage? fromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    final parts = payload.split(':');
    return fromData({
      'type': parts.first,
      'id': parts.length > 1 ? parts[1] : null,
    });
  }

  @override
  bool operator ==(Object other) =>
      other is PushMessage && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);

  @override
  String toString() => 'PushMessage($type, $id)';
}

abstract interface class PushClient {
  Future<String?> enable();

  Stream<String> get tokenRefreshes;

  Stream<PushMessage> get opened;

  Stream<PushMessage> get received;

  Future<PushMessage?> takeLaunchMessage();

  Future<void> disable();
}
