import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/screens/waiting_for_opponent_screen.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';
import 'package:provider/provider.dart';

class OutgoingRequestBanner extends StatefulWidget {
  final MatchRequest request;

  const OutgoingRequestBanner({super.key, required this.request});

  @override
  State<OutgoingRequestBanner> createState() => _OutgoingRequestBannerState();
}

class _OutgoingRequestBannerState extends State<OutgoingRequestBanner> {
  @override
  Widget build(BuildContext context) {
    final gameState = context.watch<GameStateProvider>();
    final serverNow = gameState.serverNow;
    final mainColor =
        Theme.of(context).extension<StatesColorsExtension>()?.mainColor ??
            Colors.greenAccent;

    final remaining = widget.request.expiresAt.difference(serverNow);
    final remainingClamped =
    remaining.isNegative ? Duration.zero : remaining;
    final total = widget.request.totalWindow.inMilliseconds;
    final progress = total <= 0
        ? 0.0
        : (remainingClamped.inMilliseconds / total).clamp(0.0, 1.0);
    final low = progress < 0.25;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(160),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: low
              ? Colors.redAccent.withAlpha(140)
              : Colors.white.withAlpha(40),
          width: low ? 1.4 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CHALLENGE SENT',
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
                      'Waiting for ${StringUtils.capitalizeWords(widget.request.receiver)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          WaitingForOpponentScreen(request: widget.request),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'OPEN',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.white.withAlpha(30),
              color: low ? Colors.redAccent : mainColor,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                low ? 'Expiring soon' : 'Expires in',
                style: TextStyle(
                  color: low ? Colors.redAccent : Colors.grey.shade500,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.none,
                ),
              ),
              Text(
                _formatDuration(remainingClamped),
                style: TextStyle(
                  color: low ? Colors.redAccent : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}