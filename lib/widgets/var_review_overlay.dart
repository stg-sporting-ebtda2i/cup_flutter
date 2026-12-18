import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class VarReviewOverlay extends StatefulWidget {
  final String playerName;
  final String? decision; // optional: "AWARDED", "CANCELLED", "REVIEW"

  const VarReviewOverlay({
    super.key,
    required this.playerName,
    this.decision,
  });

  static void show(
      BuildContext context, {
        required String playerName,
        String? decision,
      }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => VarReviewOverlay(
        playerName: playerName,
        decision: decision,
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (entry.mounted) entry.remove();
    });
  }

  @override
  State<VarReviewOverlay> createState() => _VarReviewOverlayState();
}

class _VarReviewOverlayState extends State<VarReviewOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    HapticFeedback.lightImpact();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = _ctrl.value;
            double opacity;
            if (t < 0.1) {
              opacity = t / 0.1;
            } else if (t > 0.9) {
              opacity = (1.0 - t) / 0.1;
            } else {
              opacity = 1.0;
            }
            opacity = opacity.clamp(0.0, 1.0);

            // Pulsing cyan
            final pulse = 0.75 + 0.25 * (1.0 - (2 * t - 1).abs());

            return Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withAlpha((opacity * 120).round()),
                  ),
                ),
                Center(
                  child: Opacity(
                    opacity: opacity * pulse,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(200),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.cyanAccent.withAlpha(200),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withAlpha(150),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.travel_explore_rounded,
                                color: Colors.cyanAccent,
                                size: 28,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                widget.decision == null
                                    ? 'VAR REVIEW'
                                    : 'VAR · ${widget.decision}',
                                style: const TextStyle(
                                  color: Colors.cyanAccent,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ],
                          ),
                          if (widget.playerName.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.playerName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}