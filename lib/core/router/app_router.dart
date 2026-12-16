import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:my_own_scanner/core/widgets/bottom_dock_nav.dart';

/// Named route paths used across the application.
abstract final class AppRoutes {
  static const String intro = '/intro';
  static const String splash = '/splash';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String confirmPdf = '/confirm-pdf';
  static const String viewerPattern = '/viewer/:id';

  static String viewer(String id) => '/viewer/$id';
}

/// Payload passed to the Confirm PDF route after a scan finishes.
@immutable
class ConfirmPdfArgs {
  const ConfirmPdfArgs({
    required this.sourcePdfPath,
    required this.pageCount,
    this.previewImagePath,
    this.sourceImagePaths = const [],
  });

  final String sourcePdfPath;
  final int pageCount;
  final String? previewImagePath;
  final List<String> sourceImagePaths;
}

/// Builds the application's [GoRouter] instance.
GoRouter createAppRouter({
  required String initialLocation,
  required WidgetBuilder introBuilder,
  required WidgetBuilder splashBuilder,
  required WidgetBuilder homeBuilder,
  required WidgetBuilder profileBuilder,
  required Widget Function(BuildContext context, ConfirmPdfArgs? args)
      confirmPdfBuilder,
  required Widget Function(BuildContext context, String documentId)
      viewerBuilder,
  required void Function(BuildContext context) onScanRequested,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.intro,
        builder: (context, state) => introBuilder(context),
      ),
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => splashBuilder(context),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final isProfile = state.uri.path.startsWith(AppRoutes.profile);
          return PrimaryNavigationShell(
            activeTab: isProfile ? PrimaryTab.profile : PrimaryTab.home,
            body: child,
            onHomeTap: () => context.go(AppRoutes.home),
            onScanTap: () => onScanRequested(context),
            onProfileTap: () => context.go(AppRoutes.profile),
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.home,
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: homeBuilder(context),
            ),
          ),
          GoRoute(
            path: AppRoutes.profile,
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: profileBuilder(context),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.confirmPdf,
        builder: (context, state) {
          final args = state.extra is ConfirmPdfArgs
              ? state.extra! as ConfirmPdfArgs
              : null;
          return confirmPdfBuilder(context, args);
        },
      ),
      GoRoute(
        path: AppRoutes.viewerPattern,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return viewerBuilder(context, id);
        },
      ),
    ],
  );
}
