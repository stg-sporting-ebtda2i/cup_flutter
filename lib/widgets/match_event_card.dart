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

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _enterController, curve: Curves.easeOut));
    _slide =
        Tween<Offset>(
          begin: Offset(_isHome ? -0.08 : 0.08, 0.05),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic),
        );
    _enterController.forward();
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: _isHome ? Alignment.centerLeft : Alignment.centerRight,
          end: _isHome ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            typeColor.withAlpha(isGoal ? 45 : 20),
            Colors.black.withAlpha(widget.isLatest ? 140 : 90),
          ],
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(_isHome ? 4 : 16),
          topRight: Radius.circular(_isHome ? 16 : 4),
          bottomLeft: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
        ),
        border: Border.all(
          color: isGoal
              ? typeColor.withAlpha(120)
              : Colors.white.withAlpha(widget.isLatest ? 80 : 40),
          width: isGoal ? 1.4 : 1.2,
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
    );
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

    // Regular squad player (may be null if unresolvable)
    final player = widget.resolved.actor;

    // Fallback name/position/club when player is null but we have a human actor
    // (or any unresolved case) — rely on SquadPlayerModel when available.
    final String displayName;
    final String displaySubtitle;
    if (player != null) {
      displayName = StringUtils.capitalizeWords(player.name);
      displaySubtitle = '${player.position} · ${player.club}';
    } else {
      // No player data at all — render nothing rather than guess
      return const SizedBox.shrink();
    }

    final Widget thumb;
    if (isHumanActor) {
      final managerUserId = -pid;
      final managerUser = _pickManagerByUserId(managerUserId);
      if (managerUser == null) return const SizedBox.shrink();
      thumb = SizedBox(
        width: 100,
        height: 100 * (1266 / 900),
        child: UserCard(width: 100, user: managerUser),
      );
    } else {
      thumb = _buildPlayerCardThumb(player);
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
        color: _sideColor.withAlpha(40),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _sideColor.withAlpha(100), width: 1),
      ),
      child: Text(
        '${s.p1} – ${s.p2}',
        style: TextStyle(
          color: _sideColor,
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
      case 'GOAL':
        return (Icons.sports_soccer_rounded, 'GOAL!', Colors.greenAccent);
      case 'PENALTY_SCORED':
        return (Icons.flag_rounded, 'PENALTY SCORED', Colors.greenAccent);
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
      default:
        return (
          Icons.info_outline_rounded,
          r.event.eventType.replaceAll('_', ' '),
          Colors.grey.shade400,
        );
    }
  }
}
