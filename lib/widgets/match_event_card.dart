import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/match_helper.dart';
import 'package:piehme_cup_flutter/models/squad_player.dart';
import 'package:piehme_cup_flutter/models/user.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';
import 'package:piehme_cup_flutter/widgets/placeholders.dart';
import 'package:piehme_cup_flutter/widgets/user_card.dart';

class MatchEventCard extends StatefulWidget {
  final ResolvedEvent resolved;
  final bool isLatest;
  final Color homeColor;
  final Color awayColor;
  final User? homeUser;
  final User? awayUser;

  const MatchEventCard({
    super.key,
    required this.resolved,
    required this.isLatest,
    required this.homeColor,
    required this.awayColor,
    this.homeUser,
    this.awayUser,
  });

  @override
  State<MatchEventCard> createState() => _MatchEventCardState();
}

class _MatchEventCardState extends State<MatchEventCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enterController;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  bool get _isHome => widget.resolved.side == 'home';
  Color get _sideColor => _isHome ? widget.homeColor : widget.awayColor;

  bool get _isCardEvent =>
      widget.resolved.event.eventType == 'YELLOW_CARD' ||
          widget.resolved.event.eventType == 'SECOND_YELLOW_CARD' ||
          widget.resolved.event.eventType == 'RED_CARD';

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(
      begin: Offset(_isHome ? -0.08 : 0.08, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic),
    );

    // Only animate the newest card on first mount; older cards appear instantly.
    if (widget.isLatest) {
      _enterController.forward();
    } else {
      _enterController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant MatchEventCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Replay ONLY when a card transitions into the "latest" state.
    if (widget.isLatest && !oldWidget.isLatest) {
      _enterController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _enterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: Align(
          alignment: _isHome ? Alignment.centerLeft : Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.85,
            ),
            child: _buildCard(),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    final (icon, label, typeColor) = _describe(widget.resolved);
    final isGoal = widget.resolved.isGoal;

    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(_isHome ? 4 : 16),
        topRight: Radius.circular(_isHome ? 16 : 4),
        bottomLeft: const Radius.circular(16),
        bottomRight: const Radius.circular(16),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _isCardEvent
                ? _cardTintFor(widget.resolved.event.eventType)
                : Colors.grey.withAlpha(isGoal ? 30 : 10),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(_isHome ? 4 : 16),
              topRight: Radius.circular(_isHome ? 16 : 4),
              bottomLeft: const Radius.circular(16),
              bottomRight: const Radius.circular(16),
            ),
            border: Border.all(
              color: typeColor.withAlpha(
                isGoal
                    ? 140
                    : _isCardEvent
                    ? 160
                    : (widget.isLatest ? 100 : 80),
              ),
              width: isGoal || _isCardEvent ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: _isHome
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(label, icon, typeColor),
              const SizedBox(height: 8),
              _buildPlayerRow(),
              if (_hasAttribution()) ...[
                const SizedBox(height: 6),
                _buildAttributionLine(),
              ],
              if (widget.resolved.isGoal &&
                  widget.resolved.event.score != null) ...[
                const SizedBox(height: 6),
                _buildScoreLine(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _cardTintFor(String type) {
    switch (type) {
      case 'YELLOW_CARD':
        return Colors.amber.withAlpha(20);
      case 'SECOND_YELLOW_CARD':
        return Colors.deepOrange.withAlpha(25);
      case 'RED_CARD':
        return Colors.redAccent.withAlpha(25);
      default:
        return Colors.grey.withAlpha(10);
    }
  }

  Widget _buildHeader(String label, IconData icon, Color typeColor) {
    final minute = "${widget.resolved.event.eventMinute}'";
    final header = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: typeColor.withAlpha(60),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: typeColor, size: 16),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: typeColor,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            decoration: TextDecoration.none,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _sideColor.withAlpha(50),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _sideColor.withAlpha(120), width: 1),
          ),
          child: Text(
            minute,
            style: TextStyle(
              color: _sideColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ],
    );

    return _isHome
        ? header
        : Row(
      mainAxisSize: MainAxisSize.min,
      children: header.children.reversed.toList(),
    );
  }

  Widget _buildPlayerRow() {
    final event = widget.resolved.event;
    final pid = event.playerId;
    final isHumanActor = pid != null && pid < 0;

    final Widget thumb;
    final String displayName;
    final String displaySubtitle;

    if (isHumanActor) {
      final managerUserId = -pid;
      final managerUser = _pickManagerByUserId(managerUserId);
      if (managerUser == null) return const SizedBox.shrink();

      thumb = SizedBox(
        width: 100,
        height: 100 * (1266 / 900),
        child: UserCard(width: 100, user: managerUser),
      );
      displayName = StringUtils.capitalizeWords(managerUser.name);
      displaySubtitle = '';
    } else {
      final player = widget.resolved.actor;
      if (player == null) return const SizedBox.shrink();

      thumb = _buildPlayerCardThumb(player);
      displayName = StringUtils.capitalizeWords(player.name);
      displaySubtitle = '${player.position} · ${player.club}';
    }

    final info = Column(
      crossAxisAlignment:
      _isHome ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          displayName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: _isHome ? TextAlign.left : TextAlign.right,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
            decoration: TextDecoration.none,
          ),
        ),
        if (displaySubtitle.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            displaySubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: _isHome ? TextAlign.left : TextAlign.right,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 11,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ],
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: _isHome
          ? [thumb, const SizedBox(width: 10), Flexible(child: info)]
          : [Flexible(child: info), const SizedBox(width: 10), thumb],
    );
  }

  User? _pickManagerByUserId(int userId) {
    if (widget.homeUser?.id == userId) return widget.homeUser;
    if (widget.awayUser?.id == userId) return widget.awayUser;
    return null;
  }

  Widget _buildPlayerCardThumb(SquadPlayerModel player) {
    const cardW = 100.0;
    const cardH = cardW * (800 / 559);

    return SizedBox(
      width: cardW,
      height: cardH,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6.8),
        child: player.imgLink != null
            ? CachedNetworkImage(
          imageUrl: player.imgLink!,
          cacheKey: player.imgKey,
          fit: BoxFit.contain,
          placeholder: (_, _) => loadingCardPlaceholder(context),
          errorWidget: (_, _, _) => errorCardPlaceholder(context),
          imageBuilder: (context, imageProvider) => Image(
            image: imageProvider,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        )
            : _playerCardFallback(player),
      ),
    );
  }

  Widget _playerCardFallback(SquadPlayerModel player) {
    return Container(
      color: Colors.grey.shade900,
      padding: const EdgeInsets.all(4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${player.rating}',
            style: TextStyle(
              color: _sideColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              decoration: TextDecoration.none,
            ),
          ),
          Text(
            player.position,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 10,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }

  bool _hasAttribution() {
    final r = widget.resolved;
    if (r.assist != null) return true;
    if (r.isSave && r.goalkeeper != null) return true;
    if (r.isSave && r.shooter != null) return true;
    return false;
  }

  Widget _buildAttributionLine() {
    final parts = <String>[];

    if (widget.resolved.assist != null) {
      parts.add(
        'assist: ${StringUtils.capitalizeWords(widget.resolved.assist!.name)}',
      );
    }
    if (widget.resolved.goalkeeper != null && widget.resolved.isSave) {
      parts.add(
        'saved by ${StringUtils.capitalizeWords(widget.resolved.goalkeeper!.name)}',
      );
    }
    if (widget.resolved.shooter != null && widget.resolved.isSave) {
      parts.add(
        'shot by ${StringUtils.capitalizeWords(widget.resolved.shooter!.name)}',
      );
    }

    if (parts.isEmpty) return const SizedBox.shrink();

    return Text(
      parts.join(' · '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: _isHome ? TextAlign.left : TextAlign.right,
      style: TextStyle(
        color: Colors.grey.shade400,
        fontSize: 11,
        fontStyle: FontStyle.italic,
        decoration: TextDecoration.none,
      ),
    );
  }

  Widget _buildScoreLine() {
    final s = widget.resolved.event.score!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withAlpha(50), width: 1),
      ),
      child: Text(
        '${s.p1} – ${s.p2}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  (IconData, String, Color) _describe(ResolvedEvent r) {
    switch (r.event.eventType) {
    // ---- Scoring ----
      case 'GOAL':
        return (Icons.sports_soccer_rounded, 'GOAL!', Colors.greenAccent);
      case 'PENALTY_SCORED':
        return (Icons.flag_rounded, 'PENALTY!', Colors.greenAccent);
      case 'OWN_GOAL':
        return (Icons.sports_soccer_rounded, 'OWN GOAL', Colors.redAccent);
      case 'PENALTY_MISSED':
        return (Icons.block_rounded, 'PENALTY MISSED', Colors.orangeAccent);
      case 'PENALTY_SAVED':
        return (Icons.back_hand_rounded, 'PENALTY SAVED', Colors.lightBlueAccent);
      case 'GOAL_DISALLOWED':
        return (Icons.gavel_rounded, 'DISALLOWED', Colors.redAccent);

    // ---- Discipline ----
      case 'YELLOW_CARD':
        return (Icons.style_rounded, 'YELLOW CARD', Colors.amber);
      case 'SECOND_YELLOW_CARD':
        return (Icons.style_rounded, 'SECOND YELLOW', Colors.deepOrange);
      case 'RED_CARD':
        return (Icons.style_rounded, 'RED CARD', Colors.redAccent);

    // ---- Match lifecycle ----
      case 'KICK_OFF':
        return (Icons.play_arrow_rounded, 'KICK OFF', Colors.white70);
      case 'HALF_TIME':
        return (Icons.pause_rounded, 'HALF TIME', Colors.white70);
      case 'SECOND_HALF_START':
        return (Icons.play_arrow_rounded, 'SECOND HALF', Colors.white70);
      case 'FULL_TIME':
        return (Icons.stop_rounded, 'FULL TIME', Colors.white70);

    // ---- Gameplay ----
      case 'SAVE':
        return (Icons.back_hand_rounded, 'SAVE', Colors.lightBlueAccent);
      case 'SHOT_BLOCKED':
        return (Icons.shield_rounded, 'BLOCKED', Colors.orange.shade300);
      case 'SHOT_OFF_TARGET':
        return (
        Icons.arrow_outward_rounded,
        'OFF TARGET',
        Colors.grey.shade400,
        );
      case 'SHOT_ON_TARGET':
        return (Icons.adjust_rounded, 'ON TARGET', Colors.lightBlueAccent);
      case 'WOODWORK_HIT':
        return (Icons.vertical_align_center_rounded, 'WOODWORK!', Colors.amber);
      case 'CORNER_KICK':
        return (Icons.flag_outlined, 'CORNER', Colors.grey.shade400);
      case 'FREE_KICK':
        return (Icons.sports_soccer_outlined, 'FREE KICK', Colors.grey.shade400);
      case 'FOUL':
        return (Icons.person_off_rounded, 'FOUL', Colors.grey.shade400);
      case 'OFFSIDE':
        return (Icons.flag_outlined, 'OFFSIDE', Colors.grey.shade400);

    // ---- VAR ----
      case 'VAR_REVIEW':
        return (Icons.travel_explore_rounded, 'VAR REVIEW', Colors.cyan);
      case 'VAR_GOAL_AWARDED':
        return (Icons.check_circle_rounded, 'GOAL AWARDED', Colors.greenAccent);
      case 'VAR_GOAL_DISALLOWED':
        return (Icons.cancel_rounded, 'GOAL DISALLOWED', Colors.redAccent);
      case 'VAR_PENALTY_AWARDED':
        return (Icons.check_circle_rounded, 'PENALTY AWARDED', Colors.greenAccent);
      case 'VAR_PENALTY_CANCELLED':
        return (Icons.cancel_rounded, 'PENALTY CANCELLED', Colors.redAccent);
      case 'VAR_CARD_UPGRADED':
        return (Icons.style_rounded, 'CARD UPGRADED', Colors.redAccent);

      default:
        return (
        Icons.info_outline_rounded,
        r.event.eventType.replaceAll('_', ' '),
        Colors.grey.shade400,
        );
    }
  }
}