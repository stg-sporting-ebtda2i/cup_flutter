class MatchEvent {
  final int id;
  final int eventMinute;
  final int sequence;
  final String eventType;
  final int userId;
  final int? playerId;
  final Map<String, dynamic> eventData;

  const MatchEvent({
    required this.id,
    required this.eventMinute,
    required this.sequence,
    required this.eventType,
    required this.userId,
    this.playerId,
    this.eventData = const {},
  });

  // --- EventDataKeys convenience getters ---
  int? get shooterId      => _asInt(eventData['shooterId']);
  int? get assistPlayerId => _asInt(eventData['assistPlayerId']);
  int? get goalkeeperId   => _asInt(eventData['goalkeeperId']);

  ({int p1, int p2})? get score {
    final s = eventData['score'];
    if (s is Map) {
      final p1 = _asInt(s['p1']);
      final p2 = _asInt(s['p2']);
      if (p1 != null && p2 != null) return (p1: p1, p2: p2);
    }
    return null;
  }

  static int? _asInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  factory MatchEvent.fromJson(Map<String, dynamic> json) => MatchEvent(
    id: (json['id'] as num).toInt(),
    eventMinute: (json['eventMinute'] as num).toInt(),
    sequence: (json['sequence'] as num).toInt(),
    eventType: json['eventType'] as String,
    userId: (json['userId'] as num).toInt(),
    playerId: (json['playerId'] as num?)?.toInt(),
    eventData: (json['eventData'] as Map?)?.cast<String, dynamic>() ?? const {},
  );
}