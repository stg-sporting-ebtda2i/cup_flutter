import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/dialogs/match_request_dialog.dart';
import 'package:piehme_cup_flutter/main.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/routes/app_routes.dart';
import 'package:piehme_cup_flutter/services/match_service.dart';
import 'package:piehme_cup_flutter/services/navigation_service.dart';

class MatchRequestProvider extends ChangeNotifier {
  final GameStateProvider gameState;

  MatchRequestProvider({required this.gameState}) {
    gameState.addListener(_onGameStateChanged);
  }

  final List<MatchRequest> _queue = [];
  final Set<int> _shown = {};
  bool _showing = false;

  void _onGameStateChanged() {
    for (final req in gameState.incomingRequests) {
      if (!req.isPending) continue;
      if (_shown.contains(req.id)) continue;
      if (_queue.any((r) => r.id == req.id)) continue;
      _queue.add(req);
    }
    _maybeResumeActiveMatch();
    _drain();
  }

  bool _autoPushedThisSession = false;
  void resumeActiveMatchIfAny() => _maybeResumeActiveMatch();

  void _maybeResumeActiveMatch() {
    final active = gameState.activeMatches;
    if (active.isEmpty) {
      _autoPushedThisSession = false;
      return;
    }
    if (_autoPushedThisSession) return;
    if (activeMatchObserver.isActiveMatchOnStack) return;

    final ctx = NavigationService.navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    final matchId = active.first.id;
    debugPrint('[resume] pushing ActiveMatchScreen for match $matchId');
    _autoPushedThisSession = true;
    Navigator.pushNamed(
      ctx,
      AppRoutes.activeMatch,
      arguments: {'matchId': matchId},
    );
  }

  Future<void> _drain() async {
    if (_showing || _queue.isEmpty) return;
    _showing = true;

    final req = _queue.removeAt(0);
    final ctx = NavigationService.navigatorKey.currentContext;

    if (ctx == null) {
      _showing = false;
      return;
    }
    _shown.add(req.id);

    final result = await MatchRequestDialog.show(
      context: ctx,
      request: req,
      serverNow: () => gameState.serverNow,
      onAccept: () => _respond(req, accept: true),
      onDecline: () => _respond(req, accept: false),
    );

    if (result == MatchRequestResponse.accepted) {
      await gameState.sync();
      // _maybeResumeActiveMatch will push ActiveMatchScreen from sync's notify
    }

    _showing = false;
    _drain();
  }

  Future<bool> _respond(MatchRequest req, {required bool accept}) async {
    try {
      if (accept) {
        await MatchService.accept(req.id);
      } else {
        await MatchService.decline(req.id);
      }
      return true;
    } catch (e) {
      if (e.toString().contains(MatchRequest.noLongerPendingMessage)) {
        await gameState.sync();
        return accept;
      }
      return false;
    }
  }

  Future<MatchRequest?> challenge(int opponentId) async {
    try {
      final req = await MatchService.challenge(opponentId);
      await gameState.sync();
      return req;
    } catch (e) {
      rethrow;
    }
  }

  @override
  void dispose() {
    gameState.removeListener(_onGameStateChanged);
    super.dispose();
  }
}
