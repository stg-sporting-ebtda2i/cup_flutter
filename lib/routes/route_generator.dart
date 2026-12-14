import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/screens/active_match_screen.dart';
import 'package:piehme_cup_flutter/screens/maintenance_screen.dart';
import 'package:piehme_cup_flutter/screens/my_card.dart';
import 'package:piehme_cup_flutter/screens/players_store.dart';
import 'package:piehme_cup_flutter/screens/positions_store.dart';
import 'package:piehme_cup_flutter/screens/rating_store.dart';
import 'package:piehme_cup_flutter/screens/icons_store.dart';
import 'package:piehme_cup_flutter/screens/lineup.dart';
import 'package:piehme_cup_flutter/screens/register.dart';
import 'package:piehme_cup_flutter/screens/requested_attendance_screen.dart';
import 'package:piehme_cup_flutter/screens/solve_quiz.dart';
import 'package:piehme_cup_flutter/screens/splash_screen.dart';
import 'package:piehme_cup_flutter/screens/waiting_for_opponent_screen.dart';
import 'app_routes.dart';
import 'package:piehme_cup_flutter/screens/login.dart';
import 'package:piehme_cup_flutter/screens/home.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const LoginPage(),
        );
      case AppRoutes.register:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const RegisterPage(),
        );
      case AppRoutes.home:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const HomePage(),
        );
      case AppRoutes.cardsStore:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => IconsStorePage(),
        );
      case AppRoutes.playersStore:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => PlayersStorePage(position: args?['position']),
        );
      case AppRoutes.lineup:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => LineupPage(userLineup: args?['userLineup']),
        );
      case AppRoutes.positionsStore:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => PositionsStorePage(),
        );
      case AppRoutes.ratingStore:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => RatingStorePage(),
        );
      case AppRoutes.quiz:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => QuizPage(quizSlug: args?['quizSlug']),
        );
      case AppRoutes.splash:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => SplashScreen(),
        );
      case AppRoutes.maintenance:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MaintenancePage(),
        );
      case AppRoutes.requestedAttendances:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => RequestedAttendance(),
        );
      case AppRoutes.userCard:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MyCardPage(),
        );
      case AppRoutes.waitingForMatch:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => WaitingForOpponentScreen(request: args?['request']),
        );
      case AppRoutes.activeMatch:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ActiveMatchScreen(matchId: args?['matchId']),
        );
      default:
        // Handle unknown routes
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}
