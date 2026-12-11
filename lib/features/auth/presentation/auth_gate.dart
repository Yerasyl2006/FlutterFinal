import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/navigation/app_shell.dart';
import '../../../core/navigation/session_scope.dart';
import 'auth_notifier.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    if (!auth.resolved) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = auth.user;
    if (user == null) return const LoginScreen();
    return SessionScope(key: ValueKey(user.id), child: const AppShell());
  }
}
