import 'dart:async';

import 'package:flutter/material.dart';
import 'package:piehme_cup_flutter/models/match_event.dart';
import 'package:piehme_cup_flutter/models/match.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/services/match_service.dart';
import 'package:piehme_cup_flutter/themes/main_colors_extension.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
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
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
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
    } catch (e, st) {
      debugPrint('ActiveMatchScreen._loadMatch error: $e\n$st');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ---- Timing (all null-safe) ----

  int _realElapsedSeconds(Match m, DateTime serverNow) =>
      serverNow.difference(m.startsAt).inSeconds;

  double _gameMinute(Match m, DateTime serverNow) {
    final elapsed = _realElapsedSeconds(m, serverNow);
    if (elapsed <= 0) return 0;
    if (elapsed >= m.durationSeconds) return _maxGameMinute.toDouble();
    return (elapsed / m.durationSeconds) * _maxGameMinute;
  }

  bool _isBeforeKickoff(Match m, DateTime serverNow) =>
      serverNow.isBefore(m.startsAt);

  bool _isFinished(Match m, DateTime serverNow) =>
      _realElapsedSeconds(m, serverNow) >= m.durationSeconds;

  List<MatchEvent> _visibleEvents(Match m, DateTime serverNow) {
    final minute = _gameMinute(m, serverNow);
    final visible = m.events.where((e) => e.eventMinute <= minute).toList()
      ..sort((a, b) => b.sequence.compareTo(a.sequence));
    return visible;
  }

  ({int p1, int p2}) _currentScore(List<MatchEvent> visible) {
    ({int p1, int p2})? last;
    for (final e in visible) {
      final s = e.score;
      if (s != null) last = s;
    }
    return last ?? (p1: 0, p2: 0);
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final gameState = context.watch<GameStateProvider>();
    final serverNow = gameState.serverNow;

    final colorsExt = Theme.of(context).extension<StatesColorsExtension>();
    final mainColorsExt = Theme.of(context).extension<MainColorsExtension>();

    final mainColor = colorsExt?.mainColor ?? Colors.greenAccent;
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
          child: SafeArea(
            child: _buildBody(m, mainColor, serverNow),
          ),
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
    final score = _currentScore(visible);
    final minute = _gameMinute(m, serverNow);

    return Column(
      children: [
        _buildScoreHeader(m, mainColor, score, beforeKickoff),
        _buildClockBar(mainColor, minute, beforeKickoff, finished),
        const SizedBox(height: 12),
        Expanded(
          child: beforeKickoff
              ? _buildKickoffCountdown(m, mainColor, serverNow)
              : visible.isEmpty
              ? _buildNoEventsYet()
              : _buildEventFeed(m, mainColor, visible),
        ),
        if (finished) _buildResultFooter(m, mainColor, score),
      ],
    );
  }

  Widget _buildScoreHeader(
      Match m,
      Color mainColor,
      ({int p1, int p2}) score,
      bool beforeKickoff,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  m.player1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'HOME',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(140),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: mainColor.withAlpha(77), width: 1.5),
            ),
            child: Text(
              beforeKickoff ? 'vs' : '${score.p1}  –  ${score.p2}',
              style: TextStyle(
                color: beforeKickoff ? Colors.grey.shade400 : Colors.white,
                fontSize: beforeKickoff ? 20 : 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                shadows: beforeKickoff
                    ? null
                    : [Shadow(color: mainColor.withAlpha(150), blurRadius: 12)],
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.player2,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'AWAY',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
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
              minHeight: 8,
              backgroundColor: Colors.black.withAlpha(102),
              color: finished ? Colors.grey.shade500 : mainColor,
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
                  color: finished ? Colors.amber.shade300 : Colors.grey.shade400,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                finished ? 'Match ended' : '$_maxGameMinute\'',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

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
            child: const Icon(Icons.schedule_rounded,
                color: Colors.black54, size: 50),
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
          Icon(Icons.hourglass_empty_rounded,
              color: Colors.grey.shade600, size: 60),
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

  Widget _buildEventFeed(Match m, Color mainColor, List<MatchEvent> events) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final event = events[index];
        return _EventCard(
          key: ValueKey('${event.id}_${event.sequence}'),
          event: event,
          mainColor: mainColor,
          isLatest: index == 0,
          homePlayer: m.player1,
          awayPlayer: m.player2,
        );
      },
    );
  }

  Widget _buildResultFooter(Match m, Color mainColor, ({int p1, int p2}) score) {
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

// ---- Event card widget ----

class _EventCard extends StatelessWidget {
  final MatchEvent event;
  final Color mainColor;
  final bool isLatest;
  final String homePlayer;
  final String awayPlayer;

  const _EventCard({
    super.key,
    required this.event,
    required this.mainColor,
    required this.isLatest,
    required this.homePlayer,
    required this.awayPlayer,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = _describe(event.eventType);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(isLatest ? 120 : 80),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLatest ? color.withAlpha(120) : Colors.white.withAlpha(20),
          width: isLatest ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(50),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _buildSubtitle(),
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            "${event.eventMinute}'",
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _buildSubtitle() {
    switch (event.eventType) {
      case 'GOAL':
        final s = event.score;
        if (s != null) return 'Score: ${s.p1} – ${s.p2}';
        return 'Goal!';
      case 'SAVE':
        return 'Goalkeeper saved the shot';
      case 'SHOT_BLOCKED':
        return 'Shot blocked';
      case 'SHOT_OFF_TARGET':
        return 'Shot off target';
      default:
        return event.eventType.replaceAll('_', ' ').toLowerCase();
    }
  }

  (IconData, String, Color) _describe(String type) {
    switch (type) {
      case 'GOAL':
        return (Icons.sports_soccer_rounded, 'GOAL!', Colors.greenAccent);
      case 'SAVE':
        return (Icons.back_hand_rounded, 'Save', Colors.lightBlueAccent);
      case 'SHOT_BLOCKED':
        return (Icons.shield_rounded, 'Shot Blocked', Colors.orange.shade300);
      case 'SHOT_OFF_TARGET':
        return (Icons.arrow_outward_rounded, 'Off Target', Colors.grey.shade400);
      default:
        return (Icons.info_outline_rounded, type, Colors.grey.shade400);
    }
  }
}