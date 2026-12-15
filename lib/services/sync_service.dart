import 'dart:convert';

import 'package:piehme_cup_flutter/models/game_state.dart';
import 'package:piehme_cup_flutter/request.dart';

class SyncService {
  static Future<GameState> sync() async {
    // Make sure your Request class prepends /api to baseUrl if needed,
    // or change this to '/api/coins' to match your Spring Boot routing.
    final response = await Request.getFrom('/sync');
    print('SYNC -> $response');
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    print('SYNC ADB -> $json');
    return GameState.fromJson(json);
  }

  /// Kept for backward-compat: callers that only need the balance.
  static Future<int> getCoins() async {
    final state = await sync();
    return state.coins;
  }
}