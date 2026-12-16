import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/core/widgets/app_brand_logo.dart';
import 'package:permission_handler/permission_handler.dart';

/// Callback that requests Android camera permission and returns whether granted.
typedef CameraPermissionRequester = Future<bool> Function();

/// First-launch onboarding screen matching the Stitch `Intro — Hero Sheet`.
class IntroScreen extends StatefulWidget {
  const IntroScreen({
    super.key,
    required this.preferences,
    required this.safExport,
    required this.onComplete,
    this.requestCameraPermission,
    this.initialCameraGranted = false,
  });

  final AppPreferencesService preferences;
  final SafExportService safExport;
  final VoidCallback onComplete;
  final CameraPermissionRequester? requestCameraPermission;
  final bool initialCameraGranted;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  late bool _cameraGranted;
  String? _folderLabel;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _cameraGranted = widget.initialCameraGranted;
    _folderLabel = widget.preferences.exportFolderLabel;
  }

  Future<void> _onCameraTap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final granted = widget.requestCameraPermission != null
          ? await widget.requestCameraPermission!()
          : (await Permission.camera.request()).isGranted;
      if (!mounted) return;
      setState(() => _cameraGranted = granted);
      if (granted) {
        ScaffoldMessenger.of(context).clearSnackBars();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Camera access is needed to scan documents. You can grant it anytime.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onFolderTap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final folder = await widget.safExport.pickExportFolder();
      if (!mounted || folder == null) return;
      await widget.preferences.setExportFolder(
        uri: folder.uri,
        label: folder.label,
      );
      if (!mounted) return;
      setState(() => _folderLabel = folder.label);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onStartScanning() async {
    await widget.preferences.setOnboardingCompleted(true);
    if (!mounted) return;
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic =
        Theme.of(context).extension<AppSemanticColors>() ?? AppSemanticColors.standard;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutterXl,
            vertical: AppSpacing.gutterLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppBrandLogo(size: 36, borderRadius: AppRadii.sm),
                  const SizedBox(width: AppSpacing.gutterMd),
                  Text(
                    'myOwnScanner',
                    style: textTheme.headlineMedium,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Instant PDF Capture',
                style: textTheme.displayLarge,
              ),
              const SizedBox(height: AppSpacing.gutterMd),
              Text(
                'Enable camera and folder access to scan and save documents.',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.section),
              _PermissionCard(
                key: const ValueKey('card-cam'),
                icon: Icons.photo_camera_outlined,
                title: 'Camera',
                statusText: _cameraGranted ? 'Allowed' : 'Tap to allow',
                granted: _cameraGranted,
                successColor: semantic.success,
                onTap: _onCameraTap,
              ),
              const SizedBox(height: AppSpacing.gutterMd),
              _PermissionCard(
                key: const ValueKey('card-dir'),
                icon: Icons.folder_open_outlined,
                title: 'Folders',
                statusText: _folderLabel != null
                    ? 'Folder: $_folderLabel'
                    : 'Tap to allow',
                granted: _folderLabel != null,
                successColor: semantic.success,
                onTap: _onFolderTap,
              ),
              const Spacer(flex: 2),
              FilledButton(
                key: const ValueKey('btn-start-scanning'),
                onPressed: _onStartScanning,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Start Scanning'),
                    SizedBox(width: AppSpacing.gutterSm),
                    Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.gutterSm),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.statusText,
    required this.granted,
    required this.successColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String statusText;
  final bool granted;
  final Color successColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(
          color: granted
              ? successColor.withValues(alpha: 0.6)
              : scheme.outlineVariant.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.gutterLg),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: granted
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadii.regular),
                ),
                child: Icon(
                  icon,
                  color: granted ? scheme.primary : scheme.onSurfaceVariant,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.gutterLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: textTheme.bodySmall?.copyWith(
                        color: granted ? successColor : scheme.onSurfaceVariant,
                        fontWeight:
                            granted ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                granted ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                color: granted ? successColor : scheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
