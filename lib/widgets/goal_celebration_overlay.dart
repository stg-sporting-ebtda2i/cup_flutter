import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';

class GoalCelebrationOverlay extends StatefulWidget {
  final String scorer;
  final String side;
  final Color color;

  const GoalCelebrationOverlay({
    super.key,
    required this.scorer,
    required this.side,
    required this.color,
  });

  static void show(
      BuildContext context, {
        required String scorer,
        required String side,
        required Color color,
      }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => GoalCelebrationOverlay(
        scorer: scorer,
        side: side,
        color: color,
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (entry.mounted) entry.remove();
    });
  }

  @override
  State<GoalCelebrationOverlay> createState() => _GoalCelebrationOverlayState();
}

class _GoalCelebrationOverlayState extends State<GoalCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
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
            if (t < 0.15) {
              opacity = t / 0.15;
            } else if (t > 0.85) {
              opacity = (1.0 - t) / 0.15;
            } else {
              opacity = 1.0;
            }
            opacity = opacity.clamp(0.0, 1.0);
        
            final scale = 0.85 + (0.15 * Curves.easeOutBack.transform(t.clamp(0.0, 1.0)));
        
            return Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: widget.color.withAlpha((opacity * 60).round()),
                  ),
                ),
                Center(
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.sports_soccer_rounded,
                            color: widget.color,
                            size: 80,
                            shadows: [
                              Shadow(
                                color: widget.color.withAlpha(180),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'GOAL!',
                            style: TextStyle(
                              color: widget.color,
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3,
                              decoration: TextDecoration.none,
                              shadows: [
                                Shadow(
                                  color: widget.color.withAlpha(180),
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            StringUtils.capitalizeWords(widget.scorer),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.none,
                            ),
                          ),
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