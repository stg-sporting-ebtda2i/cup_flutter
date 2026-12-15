import 'dart:convert';

import 'package:piehme_cup_flutter/models/match.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/request.dart';

class MatchService {
  /// Full match with events.
  static Future<Match> getMatch(int matchId) async {
    final response = await Request.getFrom('/match/$matchId');
    print('MATCH --> $response');
    print('MATCH --> ${jsonDecode(response.body) as Map<String, dynamic>}');
    return Match.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Returns the full MatchDTO on successful accept.
  static Future<Match> accept(int requestId) async {
    final response = await Request.postTo('/match-request/accept/$requestId');
    return Match.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  static Future<void> decline(int requestId) async {
    await Request.postTo('/match-request/decline/$requestId');
  }

  static Future<void> cancel(int requestId) async {
    await Request.postTo('/match-request/cancel/$requestId');
  }

  /// Returns the created MatchRequestDTO.
  static Future<MatchRequest> challenge(int opponentId) async {
    final response = await Request.postTo('/match-request/challenge/$opponentId');
    return MatchRequest.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Returns a refreshed request (status may have changed).
  static Future<MatchRequest> refresh(int requestId) async {
    final response = await Request.getFrom('/match-request/refresh/$requestId');
    return MatchRequest.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}