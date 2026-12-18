import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/dialogs/match_request_dialog.dart';
import 'package:piehme_cup_flutter/dialogs/message.dart';
import 'package:piehme_cup_flutter/models/match.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/routes/app_routes.dart';
import 'package:piehme_cup_flutter/services/match_service.dart';
import 'package:piehme_cup_flutter/services/navigation_service.dart';
import 'package:piehme_cup_flutter/navigation/route_tracker.dart';

class MatchRequestProvider extends ChangeNotifier {
  final GameStateProvider gameState;

  MatchRequestProvider({required this.gameState}) {
    gameState.addListener(_onGameStateChanged);
  }

  final List<MatchRequest> _queue = [];
  final Set<int> _shown = {};
  bool _showing = false;
  int? _currentlyShowingId;
  Match? _lastAcceptedMatch;

  static const _blockedRoutes = {
    AppRoutes.splash,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.activeMatch,
    AppRoutes.quiz,
    AppRoutes.waitingForMatch,
  };

  void _onGameStateChanged() {
    final currentIncomingIds = gameState.incomingRequests.map((r) => r.id).toSet();
    _shown.removeWhere((id) => !currentIncomingIds.contains(id));

    for (final req in gameState.incomingRequests) {
      if (!req.isPendingAt(gameState.serverNow)) continue;
      if (req.id == _currentlyShowingId) continue;
      if (_shown.contains(req.id)) continue;
      if (_queue.any((r) => r.id == req.id)) continue;
      _queue.add(req);
    }
    _drain();
  }

  Future<void> _drain() async {
    if (_showing || _queue.isEmpty) return;
    _showing = true;

    final req = _queue.removeAt(0);
    final ctx = NavigationService.navigatorKey.currentContext;

    if (ctx == null || !ctx.mounted) {
      _queue.insert(0, req);
      _showing = false;
      return;
    }

    // Skip on blocked screens — route tracked via NavigatorObserver
    final routeName = RouteTracker.instance.currentRouteName;
    if (routeName != null && _blockedRoutes.contains(routeName)) {
      debugPrint('[req] route $routeName blocked — requeueing id=${req.id}');
      _queue.insert(0, req);
      _showing = false;
      return;
    }

    if (!req.isPendingAt(gameState.serverNow)) {
      _showing = false;
      _drain();
      return;
    }

    _currentlyShowingId = req.id;
    final result = await MatchRequestDialog.show(
      context: ctx,
      request: req,
      serverNow: () => gameState.serverNow,
      shouldClose: () => _shouldDialogClose(req.id),
      onAccept: () => _respond(req, accept: true),
      onDecline: () => _respond(req, accept: false),
    );

    _currentlyShowingId = null;
    if (result == MatchRequestResponse.accepted ||
        result == MatchRequestResponse.declined ||
        result == MatchRequestResponse.expired) {
      _shown.add(req.id);
    }
    if (result == MatchRequestResponse.accepted) {
      await gameState.sync();
      final acceptedMatch = _lastAcceptedMatch;
      _lastAcceptedMatch = null;
      final navCtx = NavigationService.navigatorKey.currentContext;
      if (navCtx != null && navCtx.mounted && acceptedMatch != null) {
        Navigator.pushNamed(
          navCtx,
          AppRoutes.activeMatch,
          arguments: {'matchId': acceptedMatch.id},
        );
      }
    }
    _showing = false;
    _drain();
  }

  bool _shouldDialogClose(int requestId) {
    final incoming = gameState.incomingRequests;
    final match = incoming.where((r) => r.id == requestId).toList();
    if (match.isEmpty) return true;
    if (!match.first.isPendingAt(gameState.serverNow)) return true;
    return false;
  }

  Future<bool> _respond(MatchRequest req, {required bool accept}) async {
    try {
      if (accept) {
        final match = await MatchService.accept(req.id);
        _lastAcceptedMatch = match;
      } else {
        await MatchService.decline(req.id);
      }
      return true;
    } catch (e) {
      if (e.toString().contains(MatchRequest.noLongerPendingMessage)) {
        await gameState.sync();
        return accept;
      }
      toast(e.toString());
      return true;
    }
  }

  Future<MatchRequest?> challenge(int opponentId) async {
    try {
      final req = await MatchService.challenge(opponentId);
      return req;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> cancelOutgoing(int requestId) async {
    try {
      await MatchService.cancel(requestId);
    } catch (e) {
      toast(e.toString());
    }
    await gameState.sync();
  }

  @override
  void dispose() {
    gameState.removeListener(_onGameStateChanged);
    super.dispose();
  }
}