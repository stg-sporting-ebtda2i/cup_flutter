import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/match_event.dart';
import 'package:piehme_cup_flutter/models/match.dart';
import 'package:piehme_cup_flutter/models/match_helper.dart';
import 'package:piehme_cup_flutter/models/squad_player.dart';
import 'package:piehme_cup_flutter/models/user.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/services/match_service.dart';
import 'package:piehme_cup_flutter/services/users_service.dart';
import 'package:piehme_cup_flutter/themes/main_colors_extension.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
import 'package:piehme_cup_flutter/widgets/goal_celebration_overlay.dart';
import 'package:piehme_cup_flutter/widgets/match_event_card.dart';
import 'package:piehme_cup_flutter/widgets/user_card.dart';
import 'package:provider/provider.dart';

class ActiveMatchScreen extends StatefulWidget {
  final int matchId;

  const ActiveMatchScreen({super.key, required this.matchId});

  @override
  State<ActiveMatchScreen> createState() => _ActiveMatchScreenState();
}

class _ActiveMatchScreenState extends State<ActiveMatchScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxGameMinute = 90;

  late AnimationController _ticker;

  Match? _match;
  User? _homeUser;
  User? _awayUser;
  bool _loading = true;
  String? _error;

  int? _lastVisibleEventId;
  Color _homeColor = Colors.greenAccent;
  Color _awayColor = Colors.amber;

  @override
  void initState() {
    super.initState();
    _ticker =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 500),
          )
          ..repeat()
          ..addListener(() {
            if (mounted && _match != null) setState(() {});
          });
    _loadMatch();
  }

  Future<void> _loadMatch() async {
    try {
      final match = await MatchService.getMatch(widget.matchId);
      if (!mounted) return;
      setState(() {
        _match = match;
        _error = null;
        _loading = false;
      });
      // Pre-load both manager cards in parallel — match starts with the
      // header already populated.
      _loadUsers(match);
    } catch (e, st) {
      debugPrint('ActiveMatchScreen._loadMatch error: $e\n$st');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadUsers(Match match) async {
    try {
      final results = await Future.wait([
        UsersService.getOtherUserIcon(match.player1Id),
        UsersService.getOtherUserIcon(match.player2Id),
      ]);
      if (!mounted) return;
      setState(() {
        _homeUser = results[0];
        _awayUser = results[1];
      });
    } catch (e) {
      debugPrint('ActiveMatchScreen._loadUsers error: $e');
      // Silent failure — header falls back to placeholder cards.
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ---- Timing ----

  int _realElapsedSeconds(Match m, DateTime serverNow) =>
      serverNow.difference(m.startsAt).inSeconds;

  double _gameMinute(Match m, DateTime serverNow) {
    final elapsed = _realElapsedSeconds(m, serverNow);
    if (elapsed <= 0) return 0;
    final duration = m.effectiveDurationSeconds;
    if (elapsed >= duration) return _maxGameMinute.toDouble();
    return (elapsed / duration) * _maxGameMinute;
  }

  bool _isBeforeKickoff(Match m, DateTime serverNow) =>
      serverNow.isBefore(m.startsAt);

  bool _isFinished(Match m, DateTime serverNow) =>
      _realElapsedSeconds(m, serverNow) >= m.effectiveDurationSeconds;

  List<MatchEvent> _visibleEvents(Match m, DateTime serverNow) {
    final minute = _gameMinute(m, serverNow);
    final visible = m.events.where((e) => e.eventMinute <= minute).toList()
      ..sort((a, b) => b.sequence.compareTo(a.sequence));
    return visible;
  }

  ({int p1, int p2}) _currentScore(
    Match m,
    List<MatchEvent> visible, {
    required bool finished,
  }) {
    if (finished && m.player1Score != null && m.player2Score != null) {
      return (p1: m.player1Score!, p2: m.player2Score!);
    }
    for (final e in visible) {
      final s = e.score;
      if (s != null) return s;
    }
    return (p1: 0, p2: 0);
  }

  ResolvedEvent _resolveEvent(Match m, MatchEvent e) {
    final side = m.sideOfUser(e.userId) ?? 'home';
    SquadPlayerModel? actor;
    if (e.eventType == 'SAVE') {
      actor = m.findPlayer(e.shooterId);
    } else {
      actor = m.findPlayer(e.playerId);
    }
    return ResolvedEvent(
      event: e,
      side: side,
      actor: actor,
      shooter: m.findPlayer(e.shooterId),
      assist: m.findPlayer(e.assistPlayerId),
      goalkeeper: m.findPlayer(e.goalkeeperId),
    );
  }

  // ---- Goal celebration detection ----

  void _detectNewGoal(Match m, List<MatchEvent> visible) {
    final topVisibleId = visible.isNotEmpty ? visible.first.id : null;
    if (topVisibleId == null || topVisibleId == _lastVisibleEventId) return;

    final previousId = _lastVisibleEventId;
    _lastVisibleEventId = topVisibleId;

    // First observation of the feed — don't replay historical goals
    if (previousId == null) return;

    final newEvents = visible.where((e) => e.id > previousId).toList();
    if (newEvents.isEmpty) return;

    final goal = newEvents.firstWhere(
      (e) => e.eventType == 'GOAL' || e.eventType == 'PENALTY_SCORED',
      orElse: () => newEvents.first,
    );

    if (goal.eventType != 'GOAL' && goal.eventType != 'PENALTY_SCORED') return;

    final resolved = _resolveEvent(m, goal);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GoalCelebrationOverlay.show(
        context,
        scorer: resolved.actor?.name ?? 'Unknown',
        side: resolved.side,
        color: resolved.side == 'home' ? _homeColor : _awayColor,
      );
    });
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final gameState = context.watch<GameStateProvider>();
    final serverNow = gameState.serverNow;

    final colorsExt = Theme.of(context).extension<StatesColorsExtension>();
    final mainColorsExt = Theme.of(context).extension<MainColorsExtension>();

    _homeColor = colorsExt?.mainColor ?? Colors.greenAccent;
    _awayColor = Colors.amber;

    final mainColor = _homeColor;
    final topGradient = mainColorsExt?.topGradient ?? Colors.grey[900]!;

    final m = _match;
    final canPop = m != null && _isFinished(m, serverNow);

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Match is still in progress'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topGradient, Colors.grey[900]!],
            ),
          ),
          child: SafeArea(child: _buildBody(m, mainColor, serverNow)),
        ),
      ),
    );
  }

  Widget _buildBody(Match? m, Color mainColor, DateTime serverNow) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || m == null) {
      return _buildError(mainColor);
    }
    return _buildContent(m, mainColor, serverNow);
  }

  Widget _buildError(Color mainColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
            const SizedBox(height: 16),
            const Text(
              'Could not load match',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Unknown error',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Back', style: TextStyle(color: mainColor)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(Match m, Color mainColor, DateTime serverNow) {
    final beforeKickoff = _isBeforeKickoff(m, serverNow);
    final finished = _isFinished(m, serverNow);
    final visible = _visibleEvents(m, serverNow);
    final score = _currentScore(m, visible, finished: finished);
    final minute = _gameMinute(m, serverNow);

    _detectNewGoal(m, visible);

    return Column(
      children: [
        _buildScoreHeader(m, mainColor, score, beforeKickoff),
        _buildClockBar(mainColor, minute, beforeKickoff, finished),
        const SizedBox(height: 8),
        Expanded(
          child: beforeKickoff
              ? _buildKickoffCountdown(m, mainColor, serverNow)
              : visible.isEmpty
              ? _buildNoEventsYet()
              : _buildEventFeed(m, visible),
        ),
        if (finished) _buildResultFooter(m, mainColor, score),
      ],
    );
  }

  // ---- Header with two manager cards ----

  Widget _buildScoreHeader(
    Match m,
    Color mainColor,
    ({int p1, int p2}) score,
    bool beforeKickoff,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = ((screenWidth - 140) / 2).clamp(100.0, 120.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildManagerCard(_homeUser, cardWidth),
                const SizedBox(height: 4),
                Text(
                  'HOME',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 44),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(160),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: mainColor.withAlpha(77), width: 1.5),
              ),
              child: Text(
                beforeKickoff ? 'vs' : '${score.p1} – ${score.p2}',
                style: TextStyle(
                  color: beforeKickoff ? Colors.grey.shade400 : Colors.white,
                  fontSize: beforeKickoff ? 18 : 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                  shadows: beforeKickoff
                      ? null
                      : [
                          Shadow(
                            color: mainColor.withAlpha(150),
                            blurRadius: 12,
                          ),
                        ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildManagerCard(_awayUser, cardWidth),
                const SizedBox(height: 4),
                Text(
                  'AWAY',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagerCard(User? user, double cardWidth) {
    // Full UserCard if the user has an icon card
    if (user != null && user.iconKey != null) {
      return UserCard(width: cardWidth, user: user);
    }

    // Fallback: avatar + name (also used while loading)
    return Container(
      width: cardWidth,
      height: cardWidth * (1266 / 900),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(120),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withAlpha(40), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person,
            size: cardWidth * 0.35,
            color: Colors.grey.shade500,
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              user?.name ?? '…',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: cardWidth * 0.09,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Clock bar ----

  Widget _buildClockBar(
    Color mainColor,
    double minute,
    bool beforeKickoff,
    bool finished,
  ) {
    final progress = beforeKickoff
        ? 0.0
        : finished
        ? 1.0
        : (minute / _maxGameMinute).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.black.withAlpha(102),
              color: finished ? Colors.grey.shade500 : mainColor,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                beforeKickoff
                    ? 'Kickoff soon'
                    : finished
                    ? 'FULL TIME'
                    : "${minute.toInt()}'",
                style: TextStyle(
                  color: finished
                      ? Colors.amber.shade300
                      : Colors.grey.shade400,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                finished ? 'Match ended' : '$_maxGameMinute\'',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 10,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Kickoff countdown ----

  Widget _buildKickoffCountdown(Match m, Color mainColor, DateTime serverNow) {
    final remaining = m.startsAt.difference(serverNow);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [mainColor.withAlpha(155), mainColor],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(
                  color: mainColor.withAlpha(102),
                  blurRadius: 25,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.schedule_rounded,
              color: Colors.black54,
              size: 50,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Kickoff in',
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 14,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${remaining.inSeconds}s',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoEventsYet() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.hourglass_empty_rounded,
            color: Colors.grey.shade600,
            size: 60,
          ),
          const SizedBox(height: 16),
          Text(
            'No events yet',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Waiting for the first play…',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildEventFeed(Match m, List<MatchEvent> events) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final event = events[index];
        final resolved = _resolveEvent(m, event);
        return MatchEventCard(
          // key: ValueKey(
          //   '${event.id}_${event.sequence}_${resolved.actor?.imgLink ?? ''}',
          // ),
          resolved: resolved,
          isLatest: index == 0,
          homeColor: _homeColor,
          awayColor: _awayColor,
          homeUser: _homeUser,
          awayUser: _awayUser,
        );
      },
    );
  }

  Widget _buildResultFooter(
    Match m,
    Color mainColor,
    ({int p1, int p2}) score,
  ) {
    String result;
    Color resultColor;
    if (score.p1 > score.p2) {
      result = '${m.player1} wins!';
      resultColor = Colors.greenAccent;
    } else if (score.p2 > score.p1) {
      result = '${m.player2} wins!';
      resultColor = Colors.greenAccent;
    } else {
      result = 'Draw';
      resultColor = Colors.amber.shade300;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(140),
        border: Border(
          top: BorderSide(color: mainColor.withAlpha(77), width: 1.5),
        ),
      ),
      child: Column(
        children: [
          Text(
            'FULL TIME',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 11,
              letterSpacing: 3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            result,
            style: TextStyle(
              color: resultColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: mainColor,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Back to Home',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
