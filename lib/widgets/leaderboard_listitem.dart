import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/dialogs/message.dart';
import 'package:piehme_cup_flutter/models/user.dart';
import 'package:piehme_cup_flutter/providers/buttons_visibility_provider.dart';
import 'package:piehme_cup_flutter/providers/match_request_provider.dart';
import 'package:piehme_cup_flutter/providers/other_lineup_provider.dart';
import 'package:piehme_cup_flutter/routes/app_routes.dart';
import 'package:piehme_cup_flutter/widgets/action_icon_button.dart';
import 'package:piehme_cup_flutter/widgets/lineup_scores_panel.dart';
import 'package:piehme_cup_flutter/widgets/user_card.dart';
import 'package:provider/provider.dart';

class LeaderboardListItem extends StatefulWidget {
  final bool current;
  final User user;
  final int index;

  const LeaderboardListItem({
    super.key,
    required this.current,
    required this.user,
    required this.index,
  });

  @override
  State<LeaderboardListItem> createState() => _LeaderboardListItemState();
}

class _LeaderboardListItemState extends State<LeaderboardListItem> {
  bool _challenging = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getCardColor(),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(102),
            blurRadius: 15,
            offset: const Offset(0, 6),
            spreadRadius: 1,
          ),
          if (widget.current)
            BoxShadow(
              color: Colors.amber.withAlpha(128),
              blurRadius: 25,
              spreadRadius: 3,
            ),
        ],
        border: widget.current
            ? Border.all(color: Colors.amber, width: 2.5)
            : Border.all(color: Colors.white.withAlpha(38), width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _viewLineup(context),
          borderRadius: BorderRadius.circular(18),
          splashColor: Colors.amber.withAlpha(77),
          highlightColor: Colors.amber.withAlpha(38),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildEnhancedRankIndicator(),
                const SizedBox(width: 6),
                _buildEnhancedUserCard(),
                const SizedBox(width: 6),
                Expanded(child: _buildEnhancedStatsSection()),
                const SizedBox(width: 6),
                _buildActionButtons(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedRankIndicator() {
    return Container(
      width: 35,
      height: 35,
      decoration: BoxDecoration(
        color: _getRankColor(),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(75),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.white.withAlpha(26),
            blurRadius: 2,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          widget.index.toString().padLeft(2, '0'),
          style: TextStyle(
            fontSize: 12,
            color: Colors.white,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                blurRadius: 6,
                color: Colors.black.withAlpha(75),
                offset: const Offset(2, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedUserCard() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        UserCard(width: 110, user: widget.user),
        Positioned(
          top: 4,
          right: 4,
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: widget.user.isActive
                  ? Colors.greenAccent
                  : Colors.grey.shade600,
              shape: BoxShape.circle,
              boxShadow: widget.user.isActive
                  ? [
                      BoxShadow(
                        color: Colors.greenAccent.withAlpha(180),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
              border: Border.all(color: Colors.black54, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedStatsSection() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildPremiumStatContainer(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: StarRatingProgress(
                  rating: (widget.user.lineupRating / 100 * 5).round(),
                  starSize: 18,
                  expand: true,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.withAlpha(51),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.withAlpha(102)),
                ),
                child: Text(
                  widget.user.lineupRating.round().toString().padLeft(2, '0'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          label: 'RATING',
        ),
        const SizedBox(height: 8),
        _buildPremiumStatContainer(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: SizedBox(
                  height: 10,
                  child: LinearProgressIndicator(
                    value: widget.user.chemistry / 33,
                    backgroundColor: Colors.grey.shade700,
                    color: const Color(0xFFFAD361),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAD361).withAlpha(51),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFFAD361).withAlpha(102),
                  ),
                ),
                child: Text(
                  widget.user.chemistry.toString().padLeft(2, '0'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFFAD361),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          label: 'CHEMISTRY',
        ),
      ],
    );
  }

  Widget _buildPremiumStatContainer({
    required Widget child,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(102),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withAlpha(38), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final canChallenge =
        context.watch<ButtonsVisibilityProvider>().isVisible('Matchmaking') &&
        !widget.current &&
        widget.user.isActive;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ActionIconButton(
          icon: const ImageIcon(
            AssetImage('assets/icons/tactics.png'),
            color: Colors.blue,
            size: 18,
          ),
          color: Colors.blue,
          onPressed: () => _viewLineup(context),
          tooltip: 'View Lineup',
        ),
        if (canChallenge) const SizedBox(height: 6),
        if (canChallenge)
          ActionIconButton(
            icon: _challenging
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.redAccent,
                    ),
                  )
                : Icon(
                    Icons.sports_soccer_rounded,
                    color: canChallenge
                        ? Colors.redAccent
                        : Colors.grey.shade600,
                    size: 18,
                  ),
            color: canChallenge ? Colors.redAccent : Colors.grey.shade600,
            onPressed: (canChallenge && !_challenging)
                ? () => _challenge(context)
                : () {},
            tooltip: _challenging
                ? 'Sending…'
                : (widget.current
                      ? 'This is you'
                      : (widget.user.isActive
                            ? 'Challenge'
                            : 'User is offline')),
          ),
      ],
    );
  }

  Future<void> _challenge(BuildContext context) async {
    if (_challenging) return;
    setState(() => _challenging = true);

    final provider = context.read<MatchRequestProvider>();
    final navigator = Navigator.of(context);

    try {
      final request = await provider.challenge(widget.user.id);
      if (!mounted) return;

      if (request == null) {
        toast('Could not send challenge');
        return;
      }

      navigator.pushNamed(
        AppRoutes.waitingForMatch,
        arguments: {'request': request},
      );
    } catch (e) {
      if (!mounted) return;
      toast(e.toString());
    } finally {
      if (mounted) setState(() => _challenging = false);
    }
  }

  void _viewLineup(BuildContext context) async {
    final otherLineupProvider = context.read<OtherLineupProvider>();
    await otherLineupProvider.loadLineup(widget.user.id);
    if (!context.mounted) return;
    Navigator.pushNamed(
      context,
      AppRoutes.lineup,
      arguments: {'userLineup': false},
    );
  }

  Color _getCardColor() {
    if (widget.current) return Colors.grey[850]!.withAlpha(230);
    if (widget.index == 1) return Colors.grey[900]!.withAlpha(220);
    return Colors.grey[900]!.withAlpha(200);
  }

  Color _getRankColor() {
    if (widget.index == 1) return Colors.amber.shade400;
    if (widget.index == 2) return Colors.grey.shade400;
    if (widget.index == 3) return Colors.orange.shade500;
    return Colors.blue.shade600;
  }
}
