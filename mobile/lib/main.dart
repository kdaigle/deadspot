import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'theme/app_theme.dart';
import 'providers/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/test_screen.dart';
import 'screens/map_screen.dart';
import 'screens/history_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFF0F172A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const DeadspotApp());
}

/// Main application widget
class DeadspotApp extends StatelessWidget {
  const DeadspotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()),
      ],
      child: MaterialApp(
        title: 'Deadspot',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const HomeScreen(),
        routes: _buildRoutes(),
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }

  /// Build named routes map
  Map<String, WidgetBuilder> _buildRoutes() {
    return {
      '/home': (context) => const HomeScreen(),
      '/test': (context) => const TestScreen(),
      '/map': (context) => const MapScreen(),
      '/history': (context) => const HistoryScreen(),
      '/profile': (context) => const ProfileScreen(),
      '/settings': (context) => const SettingsScreen(),
    };
  }

  /// Handle dynamic route generation
  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    // Handle routes with arguments
    switch (settings.name) {
      case '/test':
        return MaterialPageRoute(
          builder: (context) => const TestScreen(),
          settings: settings,
        );
      case '/result':
        // Extract result ID from arguments if provided
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => const TestScreen(), // Replace with ResultScreen when created
          settings: settings,
        );
      default:
        // Return null to let the routes map handle it
        return null;
    }
  }
}

/// Route names for type-safe navigation
class Routes {
  Routes._();

  static const String home = '/home';
  static const String test = '/test';
  static const String map = '/map';
  static const String history = '/history';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String result = '/result';
}

/// Navigation helper extension
extension NavigationExtension on BuildContext {
  /// Navigate to a named route
  Future<T?> navigateTo<T>(String routeName, {Object? arguments}) {
    return Navigator.pushNamed<T>(this, routeName, arguments: arguments);
  }

  /// Replace current route with a named route
  Future<T?> replaceTo<T>(String routeName, {Object? arguments}) {
    return Navigator.pushReplacementNamed<T, dynamic>(
      this,
      routeName,
      arguments: arguments,
    );
  }

  /// Pop the current route
  void pop<T>([T? result]) {
    Navigator.pop(this, result);
  }

  /// Pop until the specified route
  void popUntil(String routeName) {
    Navigator.popUntil(this, ModalRoute.withName(routeName));
  }
}
