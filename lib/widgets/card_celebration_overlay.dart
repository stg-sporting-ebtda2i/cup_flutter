import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class CardCelebrationOverlay extends StatefulWidget {
  final String playerName;
  final String cardType; // 'YELLOW_CARD' | 'SECOND_YELLOW_CARD' | 'RED_CARD'

  const CardCelebrationOverlay({
    super.key,
    required this.playerName,
    required this.cardType,
  });

  static void show(
      BuildContext context, {
        required String playerName,
        required String cardType,
      }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => CardCelebrationOverlay(
        playerName: playerName,
        cardType: cardType,
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (entry.mounted) entry.remove();
    });
  }

  @override
  State<CardCelebrationOverlay> createState() => _CardCelebrationOverlayState();
}

class _CardCelebrationOverlayState extends State<CardCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  Color get _color {
    switch (widget.cardType) {
      case 'RED_CARD':
        return Colors.red;
      case 'SECOND_YELLOW_CARD':
        return Colors.deepOrange;
      default:
        return Colors.amber;
    }
  }

  String get _label {
    switch (widget.cardType) {
      case 'RED_CARD':
        return 'RED CARD';
      case 'SECOND_YELLOW_CARD':
        return 'SECOND YELLOW';
      default:
        return 'YELLOW CARD';
    }
  }

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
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

            final slide = 1.0 - Curves.easeOutBack.transform(
              (t * 2).clamp(0.0, 1.0),
            );
            final rotate = (t - 0.5) * 0.15;

            return Stack(
              children: [
                // Dark backdrop flash (subtle)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withAlpha((opacity * 60).round()),
                  ),
                ),
                Center(
                  child: Transform.translate(
                    offset: Offset(0, 30 * slide),
                    child: Transform.rotate(
                      angle: rotate,
                      child: Opacity(
                        opacity: opacity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // The card itself — rectangle with the color
                            Container(
                              width: 90,
                              height: 130,
                              decoration: BoxDecoration(
                                color: _color,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: _color.withAlpha(200),
                                    blurRadius: 30,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _label,
                              style: TextStyle(
                                color: _color,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                decoration: TextDecoration.none,
                                shadows: [
                                  Shadow(
                                    color: _color.withAlpha(180),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.playerName,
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
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}