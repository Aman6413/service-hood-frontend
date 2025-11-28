import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/provider_dashboard_screen.dart';

void main() {
  runApp(const ServiceHoodApp());
}

class ServiceHoodApp extends StatelessWidget {
  const ServiceHoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ServiceHood',
      theme: ThemeData(
        colorSchemeSeed: Colors.blueAccent,
        useMaterial3: true,
      ),

      // Start with login screen
      initialRoute: '/login',

      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
        '/provider-dashboard': (context) => const ProviderDashboardScreen(),
      },
    );
  }
}