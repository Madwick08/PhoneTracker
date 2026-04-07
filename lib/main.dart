import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'providers/auth_provider.dart';
import 'providers/location_provider.dart';
import 'providers/contact_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/lost_mode_provider.dart';
import 'services/fcm_service.dart';
import 'services/background_service.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/contacts/contacts_screen.dart';
import 'screens/map/live_map_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/lost_mode/lost_mode_screen.dart';
import 'screens/settings/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize background service
  await BackgroundService().initialize();

  // Initialize FCM
  await FcmService().initialize();

  runApp(const PhoneTrackerApp());
}

class PhoneTrackerApp extends StatelessWidget {
  const PhoneTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => LocationProvider()),
        ChangeNotifierProvider(create: (_) => ContactProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => LostModeProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,

        // Route management
        initialRoute: AppConstants.routeSplash,
        onGenerateRoute: (settings) {
          Widget page;
          switch (settings.name) {
            case AppConstants.routeSplash:
              page = const SplashScreen();
              break;
            case AppConstants.routeLogin:
              page = const LoginScreen();
              break;
            case AppConstants.routeRegister:
              page = const RegisterScreen();
              break;
            case AppConstants.routeDashboard:
              page = const DashboardScreen();
              break;
            case AppConstants.routeContacts:
              page = const ContactsScreen();
              break;
            case AppConstants.routeMap:
              page = const LiveMapScreen();
              break;
            case AppConstants.routeNotifications:
              page = const NotificationsScreen();
              break;
            case AppConstants.routeLostMode:
              page = const LostModeScreen();
              break;
            case AppConstants.routeSettings:
              page = const SettingsScreen();
              break;
            default:
              page = const SplashScreen();
          }

          return PageRouteBuilder(
            settings: settings,
            pageBuilder: (_, __, ___) => page,
            transitionDuration: AppConstants.pageTransition,
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOut,
                ),
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.05, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  )),
                  child: child,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
