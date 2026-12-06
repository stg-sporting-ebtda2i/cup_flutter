import 'package:piehme_cup_flutter/models/active_match.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';

class GameState {
  final int coins;
  final List<MatchRequest> incomingRequests;
  final List<MatchRequest> outgoingRequests;
  final List<ActiveMatch> activeMatches;
  final DateTime serverTime;

  const GameState({
    required this.coins,
    required this.incomingRequests,
    required this.outgoingRequests,
    required this.activeMatches,
    required this.serverTime,
  });

  factory GameState.fromJson(Map<String, dynamic> json) => GameState(
    coins: (json['coins'] as num?)?.toInt() ?? 0,
    incomingRequests: (json['incomingRequests'] as List? ?? [])
        .map((e) => MatchRequest.fromJson(e as Map<String, dynamic>))
        .toList(),
    outgoingRequests: (json['outgoingRequests'] as List? ?? [])
        .map((e) => MatchRequest.fromJson(e as Map<String, dynamic>))
        .toList(),
    activeMatches: (json['activeMatches'] as List? ?? [])
        .map((e) => ActiveMatch.fromJson(e as Map<String, dynamic>))
        .toList(),
    serverTime: DateTime.parse(json['serverTime'] as String).toLocal(),
  );
}