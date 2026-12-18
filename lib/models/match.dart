import 'package:piehme_cup_flutter/models/match_event.dart';
import 'package:piehme_cup_flutter/models/squad.dart';
import 'package:piehme_cup_flutter/models/squad_player.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';

class Match {
  final int id;
  final String player1;
  final String player2;
  final int player1Id;
  final int player2Id;
  final String status;
  final int? player1Score;
  final int? player2Score;
  final DateTime createdAt;
  final DateTime startsAt;
  final int durationSeconds;
  final List<MatchEvent> events;
  final SquadModel player1Squad;
  final SquadModel player2Squad;
  final int? maxGameMinute;   // ← NEW

  const Match({
    required this.id,
    required this.player1,
    required this.player2,
    required this.player1Id,
    required this.player2Id,
    required this.status,
    required this.createdAt,
    required this.startsAt,
    required this.durationSeconds,
    required this.player1Squad,
    required this.player2Squad,
    this.player1Score,
    this.player2Score,
    this.events = const [],
    this.maxGameMinute,       // ← NEW
  });

  bool get isFinished =>
      status.toUpperCase() == 'FINISHED' || status.toUpperCase() == 'COMPLETED';

  Duration get timeToKickoff {
    final d = startsAt.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  int get effectiveDurationSeconds => durationSeconds > 0 ? durationSeconds : 180;

  /// Max game minute for the timeline mapping. Backend can override for
  /// extra time / shootouts — falls back to 90.
  int get effectiveMaxGameMinute =>
      (maxGameMinute != null && maxGameMinute! > 0) ? maxGameMinute! : 90;

  SquadPlayerModel? findPlayer(int? playerId) {
    if (playerId == null) return null;
    return player1Squad.findPlayer(playerId)
        ?? player2Squad.findPlayer(playerId);
  }

  String? sideOfUser(int? userId) {
    if (userId == null) return null;
    if (userId == player1Id) return 'home';
    if (userId == player2Id) return 'away';
    return null;
  }

  factory Match.fromJson(Map<String, dynamic> json) => Match(
    id: (json['id'] as num).toInt(),
    player1: StringUtils.capitalizeWords(json['player1'] as String),
    player2: StringUtils.capitalizeWords(json['player2'] as String),
    player1Id: (json['player1Id'] as num).toInt(),
    player2Id: (json['player2Id'] as num).toInt(),
    status: json['status'] as String,
    player1Score: (json['player1Score'] as num?)?.toInt(),
    player2Score: (json['player2Score'] as num?)?.toInt(),
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
    durationSeconds: (json['durationSeconds'] as num).toInt(),
    events: (json['events'] as List? ?? [])
        .map((e) => MatchEvent.fromJson(e as Map<String, dynamic>))
        .toList(),
    player1Squad: SquadModel.fromJson(
      json['player1Squad'] as Map<String, dynamic>,
    ),
    player2Squad: SquadModel.fromJson(
      json['player2Squad'] as Map<String, dynamic>,
    ),
    maxGameMinute: (json['maxGameMinute'] as num?)?.toInt(),   // ← NEW
  );
}