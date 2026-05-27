import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'core/app_constants.dart';
import 'core/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/admin/admin_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(expectedRole: 'admin')..restore(),
      child: const AdminApp(),
    ),
  );
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Taxi — Администратор',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
        ),
      ),
      home: const _Root(),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isLoggedIn) {
      return const LoginScreen(
        appTitle: 'Taxi — Администратор',
        subtitle: 'Управление сервисом такси',
        icon: Icons.admin_panel_settings,
        accentColor: Colors.deepPurple,
        testAccounts: TestAccounts.admins,
        testAccountsTitle: 'Тестовый администратор',
        showGoogleSignIn: false,
        showFacebookSignIn: false,
      );
    }
    return const AdminHomeScreen();
  }
}
