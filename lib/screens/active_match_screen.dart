import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/match_event.dart';
import 'package:piehme_cup_flutter/models/match.dart';
import 'package:piehme_cup_flutter/models/match_helper.dart';
import 'package:piehme_cup_flutter/models/squad_player.dart';
import 'package:piehme_cup_flutter/models/user.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/services/match_service.dart';
import 'package:piehme_cup_flutter/services/users_service.dart';
import 'package:piehme_cup_flutter/themes/backgrounds_extension.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';
import 'package:piehme_cup_flutter/widgets/card_celebration_overlay.dart';
import 'package:piehme_cup_flutter/widgets/goal_celebration_overlay.dart';
import 'package:piehme_cup_flutter/widgets/match_event_card.dart';
import 'package:piehme_cup_flutter/widgets/phase_transition_overlay.dart';
import 'package:piehme_cup_flutter/widgets/user_card.dart';
import 'package:piehme_cup_flutter/widgets/var_review_overlay.dart';
import 'package:provider/provider.dart';
import 'package:piehme_cup_flutter/services/match_sound_service.dart';

class ActiveMatchScreen extends StatefulWidget {
  final int matchId;

  const ActiveMatchScreen({super.key, required this.matchId});

  @override
  State<ActiveMatchScreen> createState() => _ActiveMatchScreenState();
}

class _ActiveMatchScreenState extends State<ActiveMatchScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ticker;

  Match? _match;
  User? _homeUser;
  User? _awayUser;
  bool _loading = true;
  String? _error;

  int? _lastVisibleEventId;
  Color _homeColor = Colors.greenAccent;
  Color _awayColor = Colors.amber;

  // Debug event injection counter
  int _debugSeq = 1000;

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
      print('ActiveMatchScreen._loadMatch error: $e\n$st');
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
      print('ActiveMatchScreen._loadUsers error: $e');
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
    final maxMinute = m.effectiveMaxGameMinute;
    if (elapsed >= duration) return maxMinute.toDouble();
    return (elapsed / duration) * maxMinute;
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

  void _detectNewEvents(Match m, List<MatchEvent> visible) {
    final topVisibleId = visible.isNotEmpty ? visible.first.id : null;
    if (topVisibleId == null || topVisibleId == _lastVisibleEventId) return;

    final previousId = _lastVisibleEventId;
    _lastVisibleEventId = topVisibleId;

    // First observation — do not replay historical events
    if (previousId == null) return;

    final newEvents = visible
        .where((e) => e.id > previousId)
        .toList()
        .reversed
        .toList();
    if (newEvents.isEmpty) return;

    for (final e in newEvents) {
      final resolved = _resolveEvent(m, e);
      final scorerName = resolved.actor?.name != null
          ? StringUtils.capitalizeWords(resolved.actor!.name)
          : '';

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        switch (e.eventType) {
          case 'GOAL':
          case 'PENALTY_SCORED':
            MatchSoundService.instance.playGoal();
            GoalCelebrationOverlay.show(
              context,
              scorer: scorerName.isEmpty ? 'Unknown' : scorerName,
              side: resolved.side,
              color: resolved.side == 'home' ? _homeColor : _awayColor,
            );
            break;
          case 'OWN_GOAL':
            MatchSoundService.instance.playGoal();
            GoalCelebrationOverlay.show(
              context,
              scorer: 'Own Goal',
              side: resolved.side == 'home' ? 'away' : 'home', // flips side
              color: Colors.redAccent,
            );
            break;
          case 'YELLOW_CARD':
          case 'SECOND_YELLOW_CARD':
          case 'RED_CARD':
            MatchSoundService.instance.playCard();
            CardCelebrationOverlay.show(
              context,
              playerName: scorerName,
              cardType: e.eventType,
            );
            break;
          case 'VAR_REVIEW':
            MatchSoundService.instance.playVar();
            VarReviewOverlay.show(
              context,
              playerName: scorerName,
              decision: 'REVIEW',
            );
            break;
          case 'VAR_GOAL_AWARDED':
            MatchSoundService.instance.playVar();
            VarReviewOverlay.show(
              context,
              playerName: scorerName,
              decision: 'GOAL AWARDED',
            );
            break;
          case 'VAR_GOAL_DISALLOWED':
            MatchSoundService.instance.playVar();
            VarReviewOverlay.show(
              context,
              playerName: scorerName,
              decision: 'GOAL DISALLOWED',
            );
            break;
          case 'VAR_PENALTY_AWARDED':
            MatchSoundService.instance.playVar();
            VarReviewOverlay.show(
              context,
              playerName: scorerName,
              decision: 'PENALTY AWARDED',
            );
            break;
          case 'VAR_PENALTY_CANCELLED':
            MatchSoundService.instance.playVar();
            VarReviewOverlay.show(
              context,
              playerName: scorerName,
              decision: 'PENALTY CANCELLED',
            );
            break;
          case 'VAR_CARD_UPGRADED':
            MatchSoundService.instance.playVar();
            VarReviewOverlay.show(
              context,
              playerName: scorerName,
              decision: 'CARD UPGRADED',
            );
            break;
          case 'KICK_OFF':
            MatchSoundService.instance.playKickoff();
            PhaseTransitionOverlay.show(context, phase: 'KICK_OFF');
            break;
          case 'HALF_TIME':
            MatchSoundService.instance.playHalftime();
            PhaseTransitionOverlay.show(context, phase: 'HALF_TIME');
            break;
          case 'SECOND_HALF_START':
            MatchSoundService.instance.playKickoff();
            PhaseTransitionOverlay.show(context, phase: 'SECOND_HALF_START');
            break;
          case 'FULL_TIME':
            MatchSoundService.instance.playFullTime();
            PhaseTransitionOverlay.show(context, phase: 'FULL_TIME');
            break;
          default:
            // No overlay for shots/saves/blocks/etc — just the card
            break;
        }
      });
    }
  }

  // ---- Debug event injection ----

  static const _debugEventTypes = [
    'GOAL',
    'PENALTY_SCORED',
    'OWN_GOAL',
    'YELLOW_CARD',
    'SECOND_YELLOW_CARD',
    'RED_CARD',
    'VAR_REVIEW',
    'VAR_GOAL_AWARDED',
    'VAR_GOAL_DISALLOWED',
    'VAR_PENALTY_AWARDED',
    'VAR_PENALTY_CANCELLED',
    'VAR_CARD_UPGRADED',
    'KICK_OFF',
    'HALF_TIME',
    'SECOND_HALF_START',
    'FULL_TIME',
    'SAVE',
    'SHOT_BLOCKED',
    'SHOT_OFF_TARGET',
    'WOODWORK_HIT',
  ];

  void _injectDebugEvent() {
    final m = _match;
    if (m == null) return;

    final type = _debugEventTypes[_debugSeq % _debugEventTypes.length];
    final seq = _debugSeq++;

    final homePlayer = m.player1Squad.players.isNotEmpty
        ? m.player1Squad.players.first
        : null;
    final playerId = homePlayer?.playerId ?? -m.player1Id;

    final now = context.read<GameStateProvider>().serverNow;
    final minute = _gameMinute(m, now).toInt();

    final newEvent = MatchEvent(
      id: 900000 + seq,
      eventMinute: minute,
      sequence: seq,
      eventType: type,
      userId: m.player1Id,
      playerId: playerId,
      eventData: type == 'GOAL' || type == 'PENALTY_SCORED'
          ? {
              'score': {
                'p1': (m.player1Score ?? 0) + 1,
                'p2': m.player2Score ?? 0,
              },
            }
          : const {},
    );

    setState(() {
      _match = Match(
        id: m.id,
        player1: m.player1,
        player2: m.player2,
        player1Id: m.player1Id,
        player2Id: m.player2Id,
        status: m.status,
        player1Score: m.player1Score,
        player2Score: m.player2Score,
        createdAt: m.createdAt,
        startsAt: m.startsAt,
        durationSeconds: m.durationSeconds,
        events: [...m.events, newEvent],
        player1Squad: m.player1Squad,
        player2Squad: m.player2Squad,
      );
    });

    print('[debug] injected $type (id=${newEvent.id}, seq=$seq)');
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final gameState = context.watch<GameStateProvider>();
    final serverNow = gameState.serverNow;

    final colorsExt = Theme.of(context).extension<StatesColorsExtension>();

    _homeColor = colorsExt?.mainColor ?? Colors.greenAccent;
    _awayColor = Colors.amber;

    final mainColor = _homeColor;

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
            image: DecorationImage(
              fit: BoxFit.cover,
              image: AssetImage(
                Theme.of(
                  context,
                ).extension<BackgroundsExtension>()!.liveMatchBackground,
              ),
            ),
          ),
          child: SafeArea(child: _buildBody(m, mainColor, serverNow)),
        ),
        floatingActionButton: kDebugMode
            ? FloatingActionButton(
                mini: true,
                backgroundColor: Colors.purple,
                onPressed: _injectDebugEvent,
                tooltip: 'Inject debug event',
                child: const Icon(Icons.bug_report, color: Colors.white),
              )
            : null,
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

    _detectNewEvents(m, visible);

    return Column(
      children: [
        _buildScoreHeader(m, mainColor, score, beforeKickoff),
        _buildClockBar(
          mainColor,
          minute,
          beforeKickoff,
          finished,
          m.maxGameMinute ?? 90,
        ),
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
                    color: Colors.white70,
                    fontSize: 10,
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
                color: Colors.grey.withAlpha(25),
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
                    color: Colors.white70,
                    fontSize: 10,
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
    int maxGameMinute,
  ) {
    final progress = beforeKickoff
        ? 0.0
        : finished
        ? 1.0
        : (minute / maxGameMinute).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      // decoration: BoxDecoration(
      //   color: Colors.black.withAlpha(160),
      //   borderRadius: BorderRadius.circular(12),
      // ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withAlpha(30),
              color: finished ? Colors.grey.shade400 : mainColor,
            ),
          ),
          const SizedBox(height: 6),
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
                  color: finished ? mainColor : Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  decoration: TextDecoration.none,
                ),
              ),
              Text(
                finished ? 'Match ended' : '$maxGameMinute\'',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  letterSpacing: 0.5,
                  decoration: TextDecoration.none,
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
          key: ValueKey('${event.id}_${event.sequence}'),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: Colors.grey.withAlpha(35), // Semi-opaque dark footer
        border: Border(
          top: BorderSide(
            color: Colors.white.withAlpha(20), // Subtle divider
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'FULL TIME',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 11,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            result,
            style: TextStyle(
              color: resultColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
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
