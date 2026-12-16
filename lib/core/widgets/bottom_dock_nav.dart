import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';

/// Destinations highlighted in the Stitch floating bottom dock.
enum PrimaryTab { home, profile }

/// Floating pill bottom navigation dock matching the Stitch
/// `Documents — Clean Feed`, `Empty Scans`, and `Profile` screens.
class BottomDockNav extends StatelessWidget {
  const BottomDockNav({
    super.key,
    required this.activeTab,
    required this.onHomeTap,
    required this.onScanTap,
    required this.onProfileTap,
  });

  final PrimaryTab activeTab;
  final VoidCallback onHomeTap;
  final VoidCallback onScanTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          AppSpacing.gutterSm,
          AppSpacing.pageMargin,
          AppSpacing.gutterLg,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 358),
            child: Semantics(
              label: 'Primary navigation',
              container: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.8),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutterLg,
                    vertical: AppSpacing.gutterSm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _DockItem(
                        key: const ValueKey('nav-home'),
                        icon: activeTab == PrimaryTab.home
                            ? Icons.home_rounded
                            : Icons.home_outlined,
                        label: 'Home',
                        active: activeTab == PrimaryTab.home,
                        onTap: onHomeTap,
                        textTheme: textTheme,
                        scheme: scheme,
                      ),
                      _ScanPillButton(
                        key: const ValueKey('nav-scan'),
                        onTap: onScanTap,
                        textTheme: textTheme,
                        scheme: scheme,
                      ),
                      _DockItem(
                        key: const ValueKey('nav-profile'),
                        icon: activeTab == PrimaryTab.profile
                            ? Icons.person_rounded
                            : Icons.person_outlined,
                        label: 'Profile',
                        active: activeTab == PrimaryTab.profile,
                        onTap: onProfileTap,
                        textTheme: textTheme,
                        scheme: scheme,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.textTheme,
    required this.scheme,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final TextTheme textTheme;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final color = active ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      selected: active,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.full),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.gutterMd,
              vertical: AppSpacing.gutterSm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: AppSpacing.gutterXs),
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanPillButton extends StatelessWidget {
  const _ScanPillButton({
    super.key,
    required this.onTap,
    required this.textTheme,
    required this.scheme,
  });

  final VoidCallback onTap;
  final TextTheme textTheme;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scan',
      child: Material(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.full),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.gutterLg,
              vertical: AppSpacing.gutterSm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_camera_outlined,
                  size: 20,
                  color: scheme.onPrimary,
                ),
                const SizedBox(width: AppSpacing.gutterXs),
                Text(
                  'Scan',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shell scaffold wrapping top-level primary tabs with the floating [BottomDockNav].
class PrimaryNavigationShell extends StatelessWidget {
  const PrimaryNavigationShell({
    super.key,
    required this.activeTab,
    required this.body,
    required this.onHomeTap,
    required this.onScanTap,
    required this.onProfileTap,
  });

  final PrimaryTab activeTab;
  final Widget body;
  final VoidCallback onHomeTap;
  final VoidCallback onScanTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: body,
      bottomNavigationBar: BottomDockNav(
        activeTab: activeTab,
        onHomeTap: onHomeTap,
        onScanTap: onScanTap,
        onProfileTap: onProfileTap,
      ),
    );
  }
}
