import 'package:piehme_cup_flutter/models/match.dart';

enum MatchRequestResponse { accepted, declined, expired, dismissed }

class MatchRequest {
  final int id;
  final String sender;
  final String receiver;
  final String status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? respondedAt;
  final Match? match;

  const MatchRequest({
    required this.id,
    required this.sender,
    required this.receiver,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.respondedAt,
    this.match,
  });

  static const String noLongerPendingMessage = 'Match request is no longer pending';

  bool isPendingAt(DateTime now) {
    final s = status.toUpperCase();
    if (s != 'PENDING') return false;
    if (!expiresAt.isAfter(now)) return false;
    if (match != null && match!.isFinished) return false;
    return true;
  }

  Duration get totalWindow => expiresAt.difference(createdAt);

  Duration get remaining {
    final r = expiresAt.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  double get progress {
    final total = totalWindow.inMilliseconds;
    if (total <= 0) return 0;
    return (remaining.inMilliseconds / total).clamp(0.0, 1.0);
  }

  factory MatchRequest.fromJson(Map<String, dynamic> json) => MatchRequest(
    id: json['id'] as int,
    sender: json['sender'] as String,
    receiver: json['receiver'] as String,
    status: json['status'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
    respondedAt: json['respondedAt'] != null
        ? DateTime.parse(json['respondedAt'] as String).toLocal()
        : null,
    match: json['match'] != null
        ? Match.fromJson(json['match'] as Map<String, dynamic>)
        : null,
  );
}