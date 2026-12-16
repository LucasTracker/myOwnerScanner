import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_own_scanner/core/router/app_router.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';

void main() {
  group('createAppRouter & BottomDockNav', () {
    late int scanTaps;
    late GoRouter router;

    GoRouter buildRouter({String initialLocation = AppRoutes.home}) {
      scanTaps = 0;
      return createAppRouter(
        initialLocation: initialLocation,
        introBuilder: (_) => const Scaffold(body: Text('Intro Screen')),
        splashBuilder: (_) => const Scaffold(body: Text('Splash Screen')),
        homeBuilder: (_) => const Center(child: Text('Home Content')),
        profileBuilder: (_) => const Center(child: Text('Profile Content')),
        confirmPdfBuilder: (_, args) => Scaffold(
          body: Text('Confirm ${args?.pageCount ?? 0}'),
        ),
        viewerBuilder: (_, id) => Scaffold(body: Text('Viewer $id')),
        onScanRequested: (_) => scanTaps++,
      );
    }

    testWidgets('navigates between Home and Profile and triggers Scan', (
      tester,
    ) async {
      router = buildRouter();
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home Content'), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.person_outlined), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-profile')));
      await tester.pumpAndSettle();

      expect(find.text('Profile Content'), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-scan')));
      await tester.pump();
      expect(scanTaps, 1);

      await tester.tap(find.byKey(const ValueKey('nav-home')));
      await tester.pumpAndSettle();
      expect(find.text('Home Content'), findsOneWidget);
    });

    testWidgets('routes to intro, splash, confirm-pdf, and viewer/:id', (
      tester,
    ) async {
      router = buildRouter(initialLocation: AppRoutes.intro);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('Intro Screen'), findsOneWidget);

      router.go(AppRoutes.splash);
      await tester.pumpAndSettle();
      expect(find.text('Splash Screen'), findsOneWidget);

      router.push(
        AppRoutes.confirmPdf,
        extra: const ConfirmPdfArgs(sourcePdfPath: '/tmp/a.pdf', pageCount: 3),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confirm 3'), findsOneWidget);

      router.push(AppRoutes.viewer('doc-42'));
      await tester.pumpAndSettle();
      expect(find.text('Viewer doc-42'), findsOneWidget);
    });
  });
}
