import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class PhaseTransitionOverlay extends StatefulWidget {
  final String phase; // 'KICK_OFF' | 'HALF_TIME' | 'SECOND_HALF_START' | 'FULL_TIME'

  const PhaseTransitionOverlay({super.key, required this.phase});

  static void show(BuildContext context, {required String phase}) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => PhaseTransitionOverlay(phase: phase),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (entry.mounted) entry.remove();
    });
  }

  @override
  State<PhaseTransitionOverlay> createState() => _PhaseTransitionOverlayState();
}

class _PhaseTransitionOverlayState extends State<PhaseTransitionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  String get _label {
    switch (widget.phase) {
      case 'KICK_OFF':
        return 'KICK OFF';
      case 'HALF_TIME':
        return 'HALF TIME';
      case 'SECOND_HALF_START':
        return 'SECOND HALF';
      case 'FULL_TIME':
        return 'FULL TIME';
      default:
        return widget.phase.replaceAll('_', ' ');
    }
  }

  IconData get _icon {
    switch (widget.phase) {
      case 'KICK_OFF':
      case 'SECOND_HALF_START':
        return Icons.play_arrow_rounded;
      case 'HALF_TIME':
        return Icons.pause_rounded;
      case 'FULL_TIME':
        return Icons.stop_rounded;
      default:
        return Icons.info_outline;
    }
  }

  @override
  void initState() {
    super.initState();
    HapticFeedback.selectionClick();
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
            if (t < 0.15) {
              opacity = t / 0.15;
            } else if (t > 0.85) {
              opacity = (1.0 - t) / 0.15;
            } else {
              opacity = 1.0;
            }
            opacity = opacity.clamp(0.0, 1.0);

            final scale = 0.9 + 0.1 * Curves.easeOutBack.transform(
              (t * 2).clamp(0.0, 1.0),
            );

            return Container(
              color: Colors.black.withAlpha((opacity * 220).round()),
              child: Center(
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _icon,
                          color: Colors.white,
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 6,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}