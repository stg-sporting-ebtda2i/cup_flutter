import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:piehme_cup_flutter/navigation/active_match_observer.dart';
import 'package:piehme_cup_flutter/providers/attendance_provider.dart';
import 'package:piehme_cup_flutter/providers/buttons_visibility_provider.dart';
import 'package:piehme_cup_flutter/providers/game_state_provider.dart';
import 'package:piehme_cup_flutter/providers/icons_store_provider.dart';
import 'package:piehme_cup_flutter/providers/icons_text_color_provider.dart';
import 'package:piehme_cup_flutter/providers/leaderboard_provider.dart';
import 'package:piehme_cup_flutter/providers/lineup_provider.dart';
import 'package:piehme_cup_flutter/providers/match_request_provider.dart';
import 'package:piehme_cup_flutter/providers/other_lineup_provider.dart';
import 'package:piehme_cup_flutter/providers/players_store_provider.dart';
import 'package:piehme_cup_flutter/providers/positions_store_provider.dart';
import 'package:piehme_cup_flutter/providers/quizzes_provider.dart';
import 'package:piehme_cup_flutter/providers/rating_store_provider.dart';
import 'package:piehme_cup_flutter/providers/user_provider.dart';
import 'package:piehme_cup_flutter/routes/app_routes.dart';
import 'package:piehme_cup_flutter/routes/route_generator.dart';
import 'package:piehme_cup_flutter/services/navigation_service.dart';
import 'package:piehme_cup_flutter/themes/theme_switcher.dart';
import 'package:piehme_cup_flutter/themes/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

void main() {
  // SystemChrome.setSystemUIOverlayStyle(
  //   const SystemUiOverlayStyle(
  //     statusBarColor: Colors.black,
  //     systemNavigationBarColor: Colors.black,
  //     systemNavigationBarIconBrightness: Brightness.light,
  //     statusBarIconBrightness: Brightness.light,
  //   ),
  // );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GameStateProvider()..startAutoSync(),
        ),
        ChangeNotifierProvider(
          create: (ctx) =>
              MatchRequestProvider(gameState: ctx.read<GameStateProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => IconsStoreProvider()),
        ChangeNotifierProvider(create: (_) => PlayersStoreProvider()),
        ChangeNotifierProvider(create: (_) => PositionsStoreProvider()),
        ChangeNotifierProvider(create: (_) => LineupProvider()),
        ChangeNotifierProvider(create: (_) => OtherLineupProvider()),
        ChangeNotifierProvider(create: (_) => RatingStoreProvider()),
        ChangeNotifierProvider(create: (_) => LeaderboardProvider()),
        ChangeNotifierProvider(create: (_) => AttendanceProvider()),
        ChangeNotifierProvider(create: (_) => ButtonsVisibilityProvider()),
        ChangeNotifierProvider(create: (_) => QuizzesProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => IconsTextColorProvider()),
        ChangeNotifierProvider(create: (_) => ThemeSwitcher()),
      ],
      child: const PiehmeCup(),
    ),
  );
  EasyLoading.instance
    ..loadingStyle = EasyLoadingStyle.custom
    ..indicatorType = EasyLoadingIndicatorType.squareCircle
    ..indicatorColor = Colors.black
    ..textColor = Colors.black
    ..backgroundColor = Colors.greenAccent
    ..textStyle = TextStyle(
      fontWeight: FontWeight.w700,
      color: Colors.black,
      fontSize: 18,
    )
    ..indicatorSize = 70
    ..radius = 10.0
    ..userInteractions = false;
}

final activeMatchObserver = ActiveMatchObserver();

class PiehmeCup extends StatefulWidget {
  const PiehmeCup({super.key});

  @override
  State<PiehmeCup> createState() => _PiehmeCupState();
}

class _PiehmeCupState extends State<PiehmeCup> {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Give the navigator + providers a moment to be ready, then resume.
      // `_maybeResumeActiveMatch` is public-ish — expose it.
      final ctx = NavigationService.navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        final provider = ctx.read<MatchRequestProvider>();
        provider.resumeActiveMatchIfAny();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    // return Consumer<ThemeSwitcher>(
    //   builder: (context, themeSwitcher, child) {
    return MaterialApp(
      debugShowCheckedModeBanner: true,
      navigatorKey: NavigationService.navigatorKey,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: RouteGenerator.generateRoute,
      navigatorObservers: [activeMatchObserver],

      // Light theme
      theme: AppTheme.rtblTheme,

      // // Dark theme
      // darkTheme: AppTheme.rtglDarkTheme,

      // themeMode: themeSwitcher.themeMode,

      // EasyLoading builder
      builder: EasyLoading.init(),
    );
    //   },
    // );
  }
}
