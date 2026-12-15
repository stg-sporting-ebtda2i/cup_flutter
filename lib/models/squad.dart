import 'package:piehme_cup_flutter/models/squad_player.dart';

class SquadModel {
  final int userId;
  final List<SquadPlayerModel> players;

  const SquadModel({
    required this.userId,
    required this.players,
  });

  /// Lookup helper — resolve a playerId to its full player model.
  SquadPlayerModel? findPlayer(int? playerId) {
    if (playerId == null) return null;
    for (final p in players) {
      if (p.playerId == playerId) return p;
    }
    return null;
  }

  factory SquadModel.fromJson(Map<String, dynamic> json) => SquadModel(
    userId: (json['userId'] as num).toInt(),
    players: (json['players'] as List? ?? [])
        .map((e) => SquadPlayerModel.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}