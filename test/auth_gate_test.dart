import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/auth/auth_gate.dart';

Widget gate(Object? user, {bool provisioning = false}) => MaterialApp(
  home: AuthGate(
    authChanges: Stream<Object?>.value(user),
    isProvisioning: provisioning,
    signedIn: const Text('home'),
    signedOut: const Text('login'),
  ),
);

void main() {
  testWidgets('a saved session opens home', (tester) async {
    await tester.pumpWidget(gate('user'));
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('no session opens login', (tester) async {
    await tester.pumpWidget(gate(null));
    await tester.pump();
    expect(find.text('login'), findsOneWidget);
  });

  testWidgets('home waits until the new profile is written', (tester) async {
    await tester.pumpWidget(gate('user', provisioning: true));
    await tester.pump();
    expect(find.text('login'), findsOneWidget);
  });
}
