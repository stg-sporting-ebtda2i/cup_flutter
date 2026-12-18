import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/active_match.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/routes/app_routes.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
import 'package:provider/provider.dart';

class ActiveMatchBanner extends StatefulWidget {
  final ActiveMatch match;
  final VoidCallback onDismiss;

  const ActiveMatchBanner({
    super.key,
    required this.match,
    required this.onDismiss,
  });

  @override
  State<ActiveMatchBanner> createState() => _ActiveMatchBannerState();
}

class _ActiveMatchBannerState extends State<ActiveMatchBanner> {

  String _statusLabel(DateTime now) {
    if (widget.match.status.toUpperCase() == 'SCHEDULED') {
      final remaining = widget.match.startsAt.difference(now);
      if (remaining.isNegative || remaining == Duration.zero) {
        return 'Starting now';
      }
      final m = remaining.inMinutes;
      final s = remaining.inSeconds.remainder(60);
      return 'Kickoff in ${m > 0 ? '${m}m ' : ''}${s}s';
    }
    // IN_PROGRESS
    final elapsed = now.difference(widget.match.startsAt).inSeconds;
    if (elapsed <= 0) return 'Starting now';
    final duration = widget.match.effectiveDurationSeconds;
    final maxMinute = widget.match.effectiveMaxGameMinute;
    final progress = (elapsed / duration).clamp(0.0, 1.0);
    final minute = (progress * maxMinute).toInt();
    return "Live · $minute'";
  }

  bool _isLive() => widget.match.status.toUpperCase() == 'IN_PROGRESS';

  @override
  Widget build(BuildContext context) {
    final gameState = context.watch<GameStateProvider>();
    final serverNow = gameState.serverNow;
    final mainColor =
        Theme.of(context).extension<StatesColorsExtension>()?.mainColor ??
            Colors.greenAccent;
    final live = _isLive();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(160),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: live
              ? mainColor.withAlpha(140)
              : Colors.white.withAlpha(40),
          width: live ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          // Status indicator dot
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: live ? mainColor : Colors.grey.shade500,
              shape: BoxShape.circle,
              boxShadow: live
                  ? [
                BoxShadow(
                  color: mainColor.withAlpha(180),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ACTIVE MATCH',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _statusLabel(serverNow),
                  style: TextStyle(
                    color: live ? mainColor : Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pushNamed(
                context,
                AppRoutes.activeMatch,
                arguments: {'matchId': widget.match.id},
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: mainColor,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: const Text(
              'OPEN MATCH',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}