import 'package:flutter/material.dart';
import '../app_state.dart';
import 'login_page.dart';

class AuthGate extends StatelessWidget {
  final AppState appState;
  const AuthGate({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return LoginPage(appState: appState);
  }
}
