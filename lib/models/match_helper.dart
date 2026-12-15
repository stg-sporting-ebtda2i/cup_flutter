import 'package:piehme_cup_flutter/models/match_event.dart';
import 'package:piehme_cup_flutter/models/squad_player.dart';

class ResolvedEvent {
  final MatchEvent event;
  final String side;             // 'home' | 'away'
  final SquadPlayerModel? actor; // primary player (shooter / blocker / saver)
  final SquadPlayerModel? shooter;
  final SquadPlayerModel? assist;
  final SquadPlayerModel? goalkeeper;

  const ResolvedEvent({
    required this.event,
    required this.side,
    this.actor,
    this.shooter,
    this.assist,
    this.goalkeeper,
  });

  bool get isGoal => event.eventType == 'GOAL' || event.eventType == 'PENALTY_SCORED';
  bool get isSave => event.eventType == 'SAVE';
  bool get isBlocked => event.eventType == 'SHOT_BLOCKED';
  bool get isMiss => event.eventType == 'SHOT_OFF_TARGET';
}