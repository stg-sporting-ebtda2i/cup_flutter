import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:piehme_cup_flutter/models/active_match.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/services/sync_service.dart';

class GameStateProvider extends ChangeNotifier {
  // ---- Raw State ----
  int _coins = 0;
  List<MatchRequest> _incoming = const [];
  List<MatchRequest> _outgoing = const [];
  List<ActiveMatch> _activeMatches = const [];

  // The offset between the server clock and the device clock.
  // We use this so "Expires in 40s" is based on the server, not the phone's time.
  Duration _serverOffset = Duration.zero;

  bool _loaded = false;
  Timer? _timer;
  bool _polling = false;

  // ---- Getters ----
  int get coins => _coins;
  List<MatchRequest> get incomingRequests => List.unmodifiable(_incoming);
  List<MatchRequest> get outgoingRequests => List.unmodifiable(_outgoing);
  List<ActiveMatch> get activeMatches => List.unmodifiable(_activeMatches);
  bool get loaded => _loaded;

  /// Returns the current server time based on the calculated offset.
  /// Use this everywhere instead of DateTime.now() for match logic.
  DateTime get serverNow => DateTime.now().add(_serverOffset);

  // ---- Lifecycle ----

  /// Call this from main.dart to start the 15s polling loop.
  void startAutoSync({Duration interval = const Duration(seconds: 15)}) {
    if (_polling) return;
    _polling = true;
    _timer?.cancel();
    sync();
    _timer = Timer.periodic(interval, (_) => sync());
  }

  void stopAutoSync() {
    _polling = false;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    stopAutoSync();
    super.dispose();
  }

  // ---- Core Sync Logic ----

  Future<void> sync() async {
    try {
      // Capture device time before request
      final t1 = DateTime.now();

      final state = await SyncService.sync();

      // Capture device time after request
      final t2 = DateTime.now();

      // Calculate RTT (Round Trip Time) and adjust server time
      // This ensures the countdown is accurate even with network lag
      final rtt = t2.difference(t1);
      final estimatedServerNow = state.serverTime.add(rtt ~/ 2);

      _serverOffset = estimatedServerNow.difference(t2);

      // Apply state
      _coins = state.coins;
      _incoming = state.incomingRequests;
      _outgoing = state.outgoingRequests;
      _activeMatches = state.activeMatches;
      _loaded = true;

      notifyListeners();
    } catch (e) {
      // If sync fails (e.g. offline), we keep the last known state.
      // We don't notifyListeners() here so the UI doesn't flicker.
      final msg = e.toString();
      print('GameState sync failed: $msg');
      if (msg.contains('Token is not valid') ||
          msg.contains('Session expired') ||
          msg.contains('401') ||
          msg.contains('403')) {
        stopAutoSync();
      }
    }
  }
}