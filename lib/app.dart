import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:my_own_scanner/core/router/app_router.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/home_screen.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:my_own_scanner/features/onboarding/intro_screen.dart';
import 'package:my_own_scanner/features/onboarding/splash_screen.dart';
import 'package:my_own_scanner/features/profile/profile_controller.dart';
import 'package:my_own_scanner/features/profile/profile_screen.dart';
import 'package:my_own_scanner/features/scan/confirm_pdf_screen.dart';
import 'package:my_own_scanner/features/scan/scanner_service.dart';
import 'package:my_own_scanner/features/viewer/document_viewer_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

/// Root widget for the myOwnScanner Android application.
class MyOwnScannerApp extends StatefulWidget {
  const MyOwnScannerApp({
    super.key,
    required this.preferences,
    required this.database,
    required this.fileArchive,
    required this.safExport,
    required this.scannerService,
    this.splashMinDuration = const Duration(milliseconds: 500),
  });

  final AppPreferencesService preferences;
  final DocumentDatabase database;
  final FileArchiveService fileArchive;
  final SafExportService safExport;
  final ScannerService scannerService;
  final Duration splashMinDuration;

  @override
  State<MyOwnScannerApp> createState() => _MyOwnScannerAppState();
}

class _MyOwnScannerAppState extends State<MyOwnScannerApp> {
  late final LibraryController _libraryController;
  late final ProfileController _profileController;
  late final GoRouter _router;
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  bool _scanInFlight = false;

  @override
  void initState() {
    super.initState();
    _libraryController = LibraryController(
      database: widget.database,
      fileArchive: widget.fileArchive,
      preferences: widget.preferences,
      safExport: widget.safExport,
    );
    _profileController = ProfileController(
      preferences: widget.preferences,
      fileArchive: widget.fileArchive,
      safExport: widget.safExport,
    );

    final initialLocation = widget.preferences.onboardingCompleted
        ? AppRoutes.splash
        : AppRoutes.intro;

    _router = createAppRouter(
      initialLocation: initialLocation,
      introBuilder: (context) => IntroScreen(
        preferences: widget.preferences,
        safExport: widget.safExport,
        onComplete: () => _router.go(AppRoutes.splash),
      ),
      splashBuilder: (context) => SplashScreen(
        libraryController: _libraryController,
        minDisplayDuration: widget.splashMinDuration,
        onReady: () => _router.go(AppRoutes.home),
      ),
      homeBuilder: (context) => HomeScreen(
        onDocumentTap: (doc) => _router.push(AppRoutes.viewer(doc.id)),
        onCaptureFirstPage: () => _launchScanFlow(context),
      ),
      profileBuilder: (context) => const ProfileScreen(),
      confirmPdfBuilder: (context, args) {
        if (args == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Confirm PDF')),
            body: Center(
              child: FilledButton(
                onPressed: () => _router.go(AppRoutes.home),
                child: const Text('Back to Library'),
              ),
            ),
          );
        }
        return ConfirmPdfScreen(
          args: args,
          onRescan: () {
            _router.pop();
            _launchScanFlow(context);
          },
          onSaved: () => _router.go(AppRoutes.home),
        );
      },
      viewerBuilder: (context, documentId) => DocumentViewerScreen(
        documentId: documentId,
        preferences: widget.preferences,
        safExport: widget.safExport,
        onDeleted: () => _router.go(AppRoutes.home),
      ),
      onScanRequested: _launchScanFlow,
    );
  }

  Future<void> _launchScanFlow(BuildContext context) async {
    if (_scanInFlight) return;
    _scanInFlight = true;
    try {
      final outcome = await widget.scannerService.scanDocument();
      if (!mounted) return;
      switch (outcome) {
        case ScanSuccess(
            :final pdfPath,
            :final pageCount,
            :final previewImagePath,
            :final imagePaths,
          ):
          _router.push(
            AppRoutes.confirmPdf,
            extra: ConfirmPdfArgs(
              sourcePdfPath: pdfPath,
              pageCount: pageCount,
              previewImagePath: previewImagePath,
              sourceImagePaths: imagePaths,
            ),
          );
        case ScanCancelled():
          break;
        case ScanPermissionDenied(:final permanentlyDenied):
          _messengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                permanentlyDenied
                    ? 'Camera permission is disabled. Enable it in Android Settings to scan.'
                    : 'Camera permission is required to scan documents.',
              ),
              action: permanentlyDenied
                  ? const SnackBarAction(
                      label: 'Settings',
                      onPressed: openAppSettings,
                    )
                  : null,
            ),
          );
        case ScanError(:final message):
          _messengerKey.currentState?.showSnackBar(
            SnackBar(content: Text(message)),
          );
      }
    } finally {
      _scanInFlight = false;
    }
  }

  @override
  void dispose() {
    _router.dispose();
    _libraryController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LibraryController>.value(
          value: _libraryController,
        ),
        ChangeNotifierProvider<ProfileController>.value(
          value: _profileController,
        ),
      ],
      child: Consumer<ProfileController>(
        builder: (context, profile, _) {
          return MaterialApp.router(
            title: 'myOwnScanner',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messengerKey,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: profile.themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
