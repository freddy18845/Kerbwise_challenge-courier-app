import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/session_state.dart';
import 'deliveries.dart';
import 'login.dart';


/// Shows the login screen until the courier has said who they are.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<SessionState, bool>((s) => s.signedIn);
    return signedIn ? const DeliveriesPage() : const LoginPage();
  }
}