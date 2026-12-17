import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/widgets/auth_gate.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/members/providers/members_provider.dart';
import 'features/subscriptions/providers/subscriptions_provider.dart';
import 'features/payments/providers/payments_provider.dart';
import 'features/expenses/providers/expenses_provider.dart';
import 'features/reports/providers/reports_provider.dart';
import 'features/notifications/providers/notifications_provider.dart';
import 'features/staff/providers/staff_provider.dart';
import 'services/local_notifications_service.dart';

/// Top-level function required by FCM for background message handling.
/// Must NOT be inside a class — FCM spawns a separate isolate for it.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM Background] ${message.notification?.title}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Register background FCM handler BEFORE Firebase.initializeApp
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  // Initialize Local Notifications
  try {
    await LocalNotificationsService().initialize();
  } catch (e) {
    debugPrint('Local notifications init error: $e');
  }

  runApp(const GymManagerApp());
}

class GymManagerApp extends StatelessWidget {
  const GymManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, DashboardProvider>(
          create: (_) => DashboardProvider(),
          update: (_, auth, dashboard) => dashboard!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, MembersProvider>(
          create: (_) => MembersProvider(),
          update: (_, auth, members) => members!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, SubscriptionsProvider>(
          create: (_) => SubscriptionsProvider(),
          update: (_, auth, subs) => subs!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, PaymentsProvider>(
          create: (_) => PaymentsProvider(),
          update: (_, auth, payments) => payments!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ExpensesProvider>(
          create: (_) => ExpensesProvider(),
          update: (_, auth, expenses) => expenses!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ReportsProvider>(
          create: (_) => ReportsProvider(),
          update: (_, auth, reports) => reports!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificationsProvider>(
          create: (_) => NotificationsProvider(),
          update: (_, auth, notifs) => notifs!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, StaffProvider>(
          create: (_) => StaffProvider(),
          update: (_, auth, staff) => staff!..updateAuth(auth),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return MaterialApp(
            title: 'Gym Manager - مدير الصالة',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            locale: const Locale('ar', 'EG'),
            supportedLocales: const [Locale('ar', 'EG'), Locale('en', 'US')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}
