import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:my_own_scanner/features/profile/profile_controller.dart';
import 'package:provider/provider.dart';

/// Callback that selects a profile image from the gallery and returns its file path.
typedef AvatarImagePicker = Future<String?> Function();

/// Local profile and preferences screen matching Stitch `Profile — Editorial`.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.pickAvatarImage,
  });

  final AvatarImagePicker? pickAvatarImage;

  Future<void> _onEditName(BuildContext context, ProfileController profile) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditProfileNameDialog(initialName: profile.displayName),
    );
    if (updated != null) {
      await profile.updateDisplayName(updated);
    }
  }

  Future<void> _onPickAvatar(
    BuildContext context,
    ProfileController profile,
  ) async {
    String? path;
    if (pickAvatarImage != null) {
      path = await pickAvatarImage!();
    } else {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        imageQuality: 85,
      );
      path = picked?.path;
    }
    if (path == null || path.isEmpty) return;
    await profile.updateAvatarFromSourcePath(path);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final library = context.watch<LibraryController>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          AppSpacing.gutterXl,
          AppSpacing.pageMargin,
          112,
        ),
        children: [
          Text(
            'Your Profile',
            style: textTheme.displayMedium,
          ),
          const SizedBox(height: AppSpacing.gutterXl),

          // Editorial identity section
          Container(
            padding: const EdgeInsets.all(AppSpacing.gutterLg),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        key: const ValueKey('profile-display-name'),
                        style: textTheme.headlineLarge,
                      ),
                      const SizedBox(height: AppSpacing.gutterXs),
                      TextButton.icon(
                        key: const ValueKey('btn-edit-name'),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _onEditName(context, profile),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit name'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.gutterLg),
                Semantics(
                  button: true,
                  label: '${profile.displayName} profile photo',
                  child: InkWell(
                    key: const ValueKey('btn-edit-avatar'),
                    customBorder: const CircleBorder(),
                    onTap: () => _onPickAvatar(context, profile),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _ProfileAvatar(
                          avatarPath: profile.avatarPath,
                          displayName: profile.displayName,
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scheme.surfaceContainerLowest,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.photo_camera_outlined,
                              size: 13,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.gutterLg),

          // Documents Archived metric card
          Container(
            padding: const EdgeInsets.all(AppSpacing.gutterLg),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Documents Archived',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ready to export',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${library.documentCount}',
                  key: const ValueKey('profile-archived-count'),
                  style: AppTypography.monoMetric(scheme.primary),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.gutterXl),

          // Appearance preference card
          Container(
            padding: const EdgeInsets.all(AppSpacing.gutterLg),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appearance', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.gutterMd),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    key: const ValueKey('theme-mode-selector'),
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined, size: 18),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined, size: 18),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_outlined, size: 18),
                      ),
                    ],
                    selected: {profile.themeMode},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        profile.setThemeMode(selection.first);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.gutterLg),

          // Default export folder card
          Container(
            padding: const EdgeInsets.all(AppSpacing.gutterLg),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.regular),
                  ),
                  child: Icon(
                    Icons.folder_open_outlined,
                    color: scheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Export Folder', style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        profile.hasExportFolder
                            ? (profile.exportFolderLabel ?? 'Configured')
                            : 'App storage only',
                        key: const ValueKey('profile-export-folder-label'),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (profile.hasExportFolder)
                  IconButton(
                    key: const ValueKey('btn-clear-folder'),
                    tooltip: 'Clear export folder',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: profile.clearExportFolder,
                  ),
                TextButton(
                  key: const ValueKey('btn-pick-folder'),
                  onPressed: profile.pickExportFolder,
                  child: Text(profile.hasExportFolder ? 'Change' : 'Select'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.avatarPath,
    required this.displayName,
  });

  final String? avatarPath;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasFile = avatarPath != null &&
        avatarPath!.isNotEmpty &&
        File(avatarPath!).existsSync();

    if (hasFile) {
      return CircleAvatar(
        radius: 34,
        backgroundImage: FileImage(File(avatarPath!)),
      );
    }

    final initial =
        displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'M';
    return CircleAvatar(
      radius: 34,
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer,
      child: Text(
        initial,
        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: scheme.onSecondaryContainer,
            ),
      ),
    );
  }
}

class _EditProfileNameDialog extends StatefulWidget {
  const _EditProfileNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditProfileNameDialog> createState() => _EditProfileNameDialogState();
}

class _EditProfileNameDialogState extends State<_EditProfileNameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Name'),
      content: TextField(
        key: const ValueKey('profile-name-input'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Display Name',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('btn-save-name'),
          onPressed: () {
            final trimmed = _controller.text.trim();
            if (trimmed.isEmpty) {
              setState(() => _error = 'Name cannot be empty');
              return;
            }
            Navigator.of(context).pop(trimmed);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
