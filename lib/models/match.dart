import 'package:piehme_cup_flutter/models/match_event.dart';

class Match {
  final int id;
  final String player1;
  final String player2;
  final String status;
  final int? player1Score;
  final int? player2Score;
  final DateTime createdAt;
  final DateTime startsAt;
  final int durationSeconds;
  final List<MatchEvent> events;

  const Match({
    required this.id,
    required this.player1,
    required this.player2,
    required this.status,
    required this.createdAt,
    required this.startsAt,
    required this.durationSeconds,
    this.player1Score,
    this.player2Score,
    this.events = const [],
  });

  bool get isFinished =>
      status.toUpperCase() == 'FINISHED' || status.toUpperCase() == 'COMPLETED';

  Duration get timeToKickoff {
    final d = startsAt.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  factory Match.fromJson(Map<String, dynamic> json) => Match(
    id: json['id'] as int,
    player1: json['player1'] as String,
    player2: json['player2'] as String,
    status: json['status'] as String,
    player1Score: (json['player1Score'] as num?)?.toInt(),
    player2Score: (json['player2Score'] as num?)?.toInt(),
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
    durationSeconds: json['durationSeconds'] as int,
    events: (json['events'] as List? ?? [])
        .map((e) => MatchEvent.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}