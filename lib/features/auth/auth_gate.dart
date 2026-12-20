import 'package:flutter/material.dart';

import '../../core/ui/brand.dart';

/// Picks the root screen from the auth state, so a saved session skips the
/// login screen and signing out always returns to it.
class AuthGate extends StatelessWidget {
  final Stream<Object?> authChanges;

  /// True while a new account exists but its profile is not written yet.
  final bool isProvisioning;
  final Widget signedIn;
  final Widget signedOut;

  const AuthGate({
    super.key,
    required this.authChanges,
    required this.isProvisioning,
    required this.signedIn,
    required this.signedOut,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Object?>(
      stream: authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // The mark while the saved session is being looked up.
          return const Scaffold(body: Center(child: IcMark(size: 64)));
        }
        return snapshot.data != null && !isProvisioning ? signedIn : signedOut;
      },
    );
  }
}
