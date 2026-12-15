import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/match_request.dart';
import 'package:piehme_cup_flutter/themes/states_colors_extension.dart';
import 'package:piehme_cup_flutter/utils/string_utils.dart';
import 'package:piehme_cup_flutter/widgets/widgets_button.dart';
import 'package:piehme_cup_flutter/widgets/widgets_custom_outlined_button.dart';

class MatchRequestDialog extends StatefulWidget {
  final MatchRequest request;
  final DateTime Function() serverNow;
  final bool Function() shouldClose;
  final Future<bool> Function() onAccept;
  final Future<bool> Function() onDecline;

  const MatchRequestDialog({
    super.key,
    required this.request,
    required this.serverNow,
    required this.shouldClose,
    required this.onAccept,
    required this.onDecline,
  });

  static Future<MatchRequestResponse> show({
    required BuildContext context,
    required MatchRequest request,
    required DateTime Function() serverNow,
    required bool Function() shouldClose,
    required Future<bool> Function() onAccept,
    required Future<bool> Function() onDecline,
  }) {
    return showGeneralDialog<MatchRequestResponse>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'MatchRequest',
      barrierColor: Colors.black.withAlpha(180),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (ctx, _, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, _) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.elasticOut);
        return ScaleTransition(
          scale: Tween(begin: 0.8, end: 1.0).animate(curved),
          child: FadeTransition(
            opacity: anim,
            child: MatchRequestDialog(
              request: request,
              serverNow: serverNow,
              shouldClose: shouldClose,
              onAccept: onAccept,
              onDecline: onDecline,
            ),
          ),
        );
      },
    ).then((v) => v ?? MatchRequestResponse.dismissed);
  }

  @override
  State<MatchRequestDialog> createState() => _MatchRequestDialogState();
}

class _MatchRequestDialogState extends State<MatchRequestDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  Timer? _expiryTimer;

  bool _busy = false;
  bool _accepting = false;

  @override
  void initState() {
    super.initState();
    _ticker =
    AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..repeat()
      ..addListener(() {
        if (!mounted) return;
        // Close immediately if the request is no longer valid on the server
        if (!_busy && widget.shouldClose()) {
          _close(MatchRequestResponse.dismissed);
          return;
        }
        setState(() {});
      });
    _scheduleExpiry();
  }

  Duration get _remaining {
    final r = widget.request.expiresAt.difference(widget.serverNow());
    return r.isNegative ? Duration.zero : r;
  }

  double get _progress {
    final total = widget.request.totalWindow.inMilliseconds;
    if (total <= 0) return 0;
    return (_remaining.inMilliseconds / total).clamp(0.0, 1.0);
  }

  void _scheduleExpiry() {
    final remaining = _remaining;
    if (remaining == Duration.zero) {
      _close(MatchRequestResponse.expired);
      return;
    }
    _expiryTimer = Timer(remaining, () {
      if (mounted) _close(MatchRequestResponse.expired);
    });
  }

  void _close(MatchRequestResponse result) {
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  Future<void> _handleAccept() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _accepting = true;
    });
    final ok = await widget.onAccept();
    if (!mounted) return;
    if (ok) {
      _close(MatchRequestResponse.accepted);
    } else {
      setState(() {
        _busy = false;
        _accepting = false;
      });
    }
  }

  Future<void> _handleDecline() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _accepting = false;
    });
    final ok = await widget.onDecline();
    if (!mounted) return;
    if (ok) {
      _close(MatchRequestResponse.declined);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mainColor =
        Theme.of(context).extension<StatesColorsExtension>()!.mainColor;

    return PopScope(
      canPop: false,
      child: Center(
        child: AlertDialog(
          backgroundColor: Colors.grey[900],
          elevation: 24,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
            side: BorderSide(color: mainColor.withAlpha(77), width: 1.5),
          ),
          shadowColor: Colors.black.withAlpha(128),
          insetPadding: const EdgeInsets.all(30),
          contentPadding: EdgeInsets.zero,
          content: Container(
            width: double.maxFinite,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.grey[850]!,
                  Colors.grey[900]!,
                  Colors.grey[850]!,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(mainColor),
                _buildTitle(),
                const SizedBox(height: 8),
                _buildChallengeLine(),
                if (widget.request.match != null) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildVsRow(mainColor),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildMatchMeta(mainColor),
                  ),
                ],
                const SizedBox(height: 24),
                _buildCountdown(mainColor),
                const SizedBox(height: 24),
                _buildButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color mainColor) => Padding(
    padding: const EdgeInsets.all(20),
    child: Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [mainColor.withAlpha(155), mainColor],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: mainColor.withAlpha(102),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const Icon(Icons.sports_soccer_rounded,
          color: Colors.black54, size: 35),
    ),
  );

  Widget _buildTitle() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 20),
    child: Text(
      'Match Challenge',
      style: TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
      textAlign: TextAlign.center,
    ),
  );

  Widget _buildChallengeLine() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Text.rich(
      TextSpan(
        style: TextStyle(
          color: Colors.grey.shade300,
          fontSize: 16,
          height: 1.4,
        ),
        children: [
          TextSpan(
            text: StringUtils.capitalizeWords(widget.request.sender),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const TextSpan(text: ' wants to challenge you!'),
        ],
      ),
      textAlign: TextAlign.center,
    ),
  );

  Widget _buildVsRow(Color mainColor) {
    final m = widget.request.match!;
    return Row(
      children: [
        Expanded(
          child: _playerChip(m.player1,
              isSender: m.player1 == widget.request.sender),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'VS',
            style: TextStyle(
              color: mainColor,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              shadows: [Shadow(color: mainColor.withAlpha(150), blurRadius: 8)],
            ),
          ),
        ),
        Expanded(
          child: _playerChip(m.player2,
              isSender: m.player2 == widget.request.sender),
        ),
      ],
    );
  }

  Widget _playerChip(String name, {required bool isSender}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(102),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: isSender
            ? Colors.amber.withAlpha(120)
            : Colors.white.withAlpha(30),
        width: isSender ? 1.5 : 1,
      ),
    ),
    child: Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: Colors.grey[800],
          child: Icon(Icons.person, color: Colors.grey.shade300, size: 22),
        ),
        const SizedBox(height: 6),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (isSender)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'CHALLENGER',
              style: TextStyle(
                color: Colors.amber.shade300,
                fontSize: 8,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _buildMatchMeta(Color mainColor) {
    final m = widget.request.match!;
    final kickoff = m.startsAt.difference(widget.serverNow());
    final kickoffLabel = kickoff.isNegative || kickoff == Duration.zero
        ? 'Starting now'
        : 'Kickoff in ${_formatDuration(kickoff)}';
    final durationLabel =
        '${m.durationSeconds ~/ 60}m ${m.durationSeconds % 60}s';

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _metaPill(Icons.timer_outlined, kickoffLabel, mainColor),
        const SizedBox(width: 8),
        _metaPill(Icons.hourglass_bottom_rounded, durationLabel, mainColor),
      ],
    );
  }

  Widget _metaPill(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(77),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white.withAlpha(25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade300,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _buildCountdown(Color mainColor) {
    final progress = _progress;
    final remaining = _remaining;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Expires in',
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                _formatDuration(remaining),
                style: TextStyle(
                  color: progress < 0.25
                      ? Colors.redAccent
                      : Colors.amber.shade300,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.black.withAlpha(102),
              color: progress < 0.25 ? Colors.redAccent : mainColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(77),
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(20),
        bottomRight: Radius.circular(20),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: CustomOutlinedButton(
            onPressed: _busy ? () {} : _handleDecline,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: CustomButton(
            text: 'Accept',
            onPressed: _busy ? () {} : _handleAccept,
            isLoading: _accepting && _busy,
          ),
        ),
      ],
    ),
  );

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}