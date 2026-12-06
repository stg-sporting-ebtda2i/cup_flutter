import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/dialogs/message.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/routes/app_routes.dart';
import 'package:piehme_cup_flutter/services/match_service.dart';
import 'package:piehme_cup_flutter/themes/main_colors_extension.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';
import 'package:piehme_cup_flutter/widgets/widgets_custom_outlined_button.dart';
import 'package:provider/provider.dart';

class WaitingForOpponentScreen extends StatefulWidget {
  final MatchRequest request;

  const WaitingForOpponentScreen({super.key, required this.request});

  @override
  State<WaitingForOpponentScreen> createState() =>
      _WaitingForOpponentScreenState();
}

class _WaitingForOpponentScreenState extends State<WaitingForOpponentScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _ticker;

  Timer? _pollTimer;
  Timer? _expiryTimer;

  late MatchRequest _current;
  bool _cancelling = false;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _current = widget.request;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    // Ticker only exists to redraw the countdown bar smoothly
    _ticker =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat()
          ..addListener(() {
            if (mounted) setState(() {});
          });

    _startPolling();
    _scheduleExpiry();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  void _scheduleExpiry() {
    final now = context.read<GameStateProvider>().serverNow;
    final remaining = _current.expiresAt.difference(now);
    if (remaining.isNegative) {
      _handleOutcome('EXPIRED');
      return;
    }
    _expiryTimer = Timer(remaining, () {
      if (mounted) _handleOutcome('EXPIRED');
    });
  }

  Future<void> _poll() async {
    if (_resolving) return;

    final refreshed = await MatchService.refresh(_current.id);
    if (!mounted) return;

    _current = refreshed;
    final status = refreshed.status.toUpperCase();

    if (status == 'PENDING') return;

    _handleOutcome(status);
  }

  Future<void> _handleOutcome(String status) async {
    if (_resolving || !mounted) return;
    _resolving = true;

    _pollTimer?.cancel();
    _expiryTimer?.cancel();

    if (!mounted) return;

    switch (status) {
      case 'ACCEPTED':
        final matchId = _current.match?.id;
        if (matchId != null) {
          Navigator.pushReplacementNamed(
            context,
            AppRoutes.activeMatch,
            arguments: {'matchId': matchId},
          );
        }
        break;
      case 'DECLINED':
        toast('Challenge was declined');
        Navigator.of(context).pop();
        break;
      case 'EXPIRED':
        toast('Challenge expired');
        Navigator.of(context).pop();
        break;
      case 'CANCELLED':
        Navigator.of(context).pop();
        break;
    }

    // Refresh sync state so the outgoingRequests list empties
    if (mounted) {
      await context.read<GameStateProvider>().sync();
    }
  }

  Future<void> _cancel() async {
    if (_cancelling) return;
    setState(() => _cancelling = true);

    try {
      await MatchService.cancel(_current.id);
      if (!mounted) return;
      _resolving = true;
      _pollTimer?.cancel();
      _expiryTimer?.cancel();
      toast('Challenge cancelled');
      await context.read<GameStateProvider>().sync();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      toast(e.toString());
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _expiryTimer?.cancel();
    _pulseController.dispose();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mainColor = Theme.of(
      context,
    ).extension<StatesColorsExtension>()!.mainColor;
    final topGradient = Theme.of(
      context,
    ).extension<MainColorsExtension>()!.topGradient;

    final remaining = _remaining;
    final progress = _progress;

    return PopScope(
      canPop: false,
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
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  _buildPulsingAvatar(mainColor),
                  const SizedBox(height: 40),
                  Text(
                    'Challenge Sent',
                    style: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Waiting for ${StringUtils.capitalizeWords(_current.receiver)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'They have ${_formatDuration(remaining)} to respond',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  ),
                  const SizedBox(height: 40),
                  _buildProgressBar(progress, mainColor),
                  const Spacer(),
                  _buildCancelButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPulsingAvatar(Color mainColor) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = 1.0 + (_pulseController.value * 0.08);
        final glowAlpha = 60 + (_pulseController.value * 100).round();

        return Transform.scale(
          scale: scale,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [mainColor.withAlpha(155), mainColor],
              ),
              boxShadow: [
                BoxShadow(
                  color: mainColor.withAlpha(glowAlpha),
                  blurRadius: 30,
                  spreadRadius: 6,
                ),
              ],
            ),
            child: const Icon(
              Icons.sports_kabaddi_rounded,
              color: Colors.black54,
              size: 55,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(double progress, Color mainColor) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 12,
            backgroundColor: Colors.black.withAlpha(102),
            color: progress < 0.25 ? Colors.redAccent : mainColor,
          ),
        ),
      ],
    );
  }

  Widget _buildCancelButton() {
    return SizedBox(
      width: double.infinity,
      child: CustomOutlinedButton(
        onPressed: _cancelling || _resolving ? null : _cancel,
        text: _cancelling ? 'Cancelling…' : 'Cancel Challenge',
      ),
    );
  }

  Duration get _remaining {
    final now = context.read<GameStateProvider>().serverNow;
    final r = _current.expiresAt.difference(now);
    return r.isNegative ? Duration.zero : r;
  }

  double get _progress {
    final total = _current.totalWindow.inMilliseconds;
    if (total <= 0) return 0;
    return (_remaining.inMilliseconds / total).clamp(0.0, 1.0);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

}
