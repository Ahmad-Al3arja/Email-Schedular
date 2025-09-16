import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/dashboard.dart';
import 'screens/login_screen.dart';
import 'providers/auth_provider.dart';

void main() {
  runApp(const ProviderScope(child: App()));
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    print('Main.dart build - checking: ${auth.checking}, isAuthed: ${auth.isAuthed}, token: ${auth.token?.isNotEmpty ?? false}');

    return MaterialApp(
      title: 'Email Scheduler Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E7D32),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
        cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(vertical: 6)),
      ),
      home: auth.checking
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : (auth.isAuthed ? const DashboardScreen() : const LoginScreen()),
    );
  }
}