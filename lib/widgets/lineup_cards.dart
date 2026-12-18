import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/providers/base_lineup_provider.dart';
import 'package:piehme_cup_flutter/providers/buttons_visibility_provider.dart';
import 'package:piehme_cup_flutter/utils/card_utils.dart';
import 'package:provider/provider.dart';

class Lineup extends StatefulWidget {
  final bool userLineup;
  final BaseLineupProvider provider;

  const Lineup({
    super.key,
    required this.userLineup,
    required this.provider,
  });

  @override
  State<Lineup> createState() => _LineupState();
}

class _LineupState extends State<Lineup>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late double _cardHeight;
  late bool _storeOpened = false;
  late AnimationController _animationController;
  late List<Animation<double>> _cardAnimations;
  late List<Animation<Offset>> _cardPositions;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _storeOpened = context.read<ButtonsVisibilityProvider>().isVisible('Store');
    widget.provider.resetAddedCards();

    _animationController = AnimationController(
      duration: Duration(milliseconds: 2000),
      vsync: this,
    );

    _cardAnimations = List.generate(11, (index) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Interval(
            (0.08 * index).clamp(0.0, 0.8),
            (0.08 * index + 0.4).clamp(0.0, 1.0),
            curve: Curves.elasticOut,
          ),
        ),
      );
    });

    _cardPositions = List.generate(11, (index) {
      Offset startOffset;
      if (index == 0) {
        startOffset = Offset(-2.0, 0.0);
      } else if (index == 2) {
        startOffset = Offset(2.0, 0.0);
      } else if (index == 1) {
        startOffset = Offset(0.0, -2.0);
      } else if (index >= 3 && index <= 5) {
        startOffset = Offset(0.0, -1.5);
      } else if (index >= 6 && index <= 9) {
        startOffset = Offset(0.0, 1.5);
      } else {
        startOffset = Offset(0.0, 2.0);
      }

      return Tween<Offset>(
        begin: startOffset,
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Interval(
            (0.08 * index).clamp(0.0, 0.8),
            (0.08 * index + 0.4).clamp(0.0, 1.0),
            curve: Curves.elasticOut,
          ),
        ),
      );
    });

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    widget.provider.resetAddedCards();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.provider.resetAddedCards();
  }

  @override
  void didUpdateWidget(covariant Lineup oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.provider.resetAddedCards();
  }

  @override
  Widget build(BuildContext context) {
    _cardHeight = MediaQuery.of(context).size.height / 6.5;

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Front Row (LW, ST, RW)
        Padding(
          padding: const EdgeInsets.fromLTRB(25, 0, 25, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildAnimatedCard('LW', 0),
              Transform.translate(
                offset: Offset(0, -40),
                child: _buildAnimatedCard('ST', 1),
              ),
              _buildAnimatedCard('RW', 2),
            ],
          ),
        ),
        // Back Row (LCM, CAM, RCM)
        Padding(
          padding: const EdgeInsets.fromLTRB(50, 0, 50, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildAnimatedCard('CM', 3),
              Transform.translate(
                offset: Offset(0, -30),
                child: _buildAnimatedCard('CAM', 4),
              ),
              _buildAnimatedCard('CM', 5),
            ],
          ),
        ),
        // Center Row (LB, LCB, RCB, RB)
        // FIX: wrap in SizedBox(height: _cardHeight) so the Row has a
        // bounded cross-axis and doesn't overflow. Was previously
        // unwrapped and produced RenderFlex overflow by 99832px.
        SizedBox(
          height: _cardHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildAnimatedCard('LB', 6),
              _buildAnimatedCard('CB', 7),
              _buildAnimatedCard('CB', 8),
              _buildAnimatedCard('RB', 9),
            ],
          ),
        ),
        // Goalkeeper (GK)
        _buildAnimatedCard('GK', 10),
      ],
    );
  }

  Widget _buildAnimatedCard(String position, int animationIndex) {
    return AnimatedBuilder(
      animation: Listenable.merge(
          [_cardAnimations[animationIndex], _cardPositions[animationIndex]]),
      builder: (context, child) {
        final scale = _cardAnimations[animationIndex].value;
        return Transform(
          transform: Matrix4.identity()
            ..translateByDouble(
              _cardPositions[animationIndex].value.dx * 100,
              _cardPositions[animationIndex].value.dy * 50,
              0,
              1
            )
            ..scaleByDouble(scale, scale, 1.0, 1.0),
          child: Opacity(
            // FIX: ElasticOutCurve overshoots 1.0 — clamp so Opacity's
            // assertion (0.0 ≤ opacity ≤ 1.0) doesn't fire every frame.
            opacity: scale.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: getCard(position),
    );
  }

  Widget getCard(String position) {
    return CardsUtils.getCard(
        position: position,
        context: context,
        cardHeight: _cardHeight,
        clickable: widget.userLineup && _storeOpened,
        provider: widget.provider);
  }
}
