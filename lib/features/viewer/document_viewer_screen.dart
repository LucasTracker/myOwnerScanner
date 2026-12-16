import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// Builder for rendering the PDF surface (injectable for deterministic widget tests).
typedef PdfSurfaceBuilder = Widget Function(
  BuildContext context,
  String pdfPath,
  void Function(int currentPage, int totalPages) onPageChanged,
);

/// Callback that invokes the platform share sheet for a PDF file.
typedef PdfShareHandler = Future<void> Function(ScannedDocument document);

/// Minimalist multi-page PDF viewer styled with the Stitch design system.
class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.documentId,
    required this.preferences,
    required this.safExport,
    required this.onDeleted,
    this.pdfSurfaceBuilder,
    this.shareHandler,
  });

  final String documentId;
  final AppPreferencesService preferences;
  final SafExportService safExport;
  final VoidCallback onDeleted;
  final PdfSurfaceBuilder? pdfSurfaceBuilder;
  final PdfShareHandler? shareHandler;

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  int _currentPage = 1;
  int? _totalPages;

  Future<void> _onShare(ScannedDocument doc) async {
    try {
      if (widget.shareHandler != null) {
        await widget.shareHandler!(doc);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(doc.pdfPath, mimeType: 'application/pdf')],
            title: doc.title,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share document: $error')),
      );
    }
  }

  Future<void> _onExportToFolder(ScannedDocument doc) async {
    var folderUri = widget.preferences.exportFolderUri;
    var folderLabel = widget.preferences.exportFolderLabel;

    if (folderUri == null || folderUri.isEmpty) {
      final picked = await widget.safExport.pickExportFolder();
      if (!mounted || picked == null) return;
      await widget.preferences.setExportFolder(
        uri: picked.uri,
        label: picked.label,
      );
      folderUri = picked.uri;
      folderLabel = picked.label;
    }

    if (!mounted) return;
    final library = context.read<LibraryController>();
    final result = await library.exportDocumentToFolder(doc, folderUri);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.succeeded
              ? 'Exported "${doc.title}.pdf" to ${folderLabel ?? 'folder'}'
              : (result.errorMessage ?? 'Export failed'),
        ),
      ),
    );
  }

  Future<void> _onRename(ScannedDocument doc) async {
    final confirmed = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDocumentDialog(initialTitle: doc.title),
    );

    if (confirmed == null || !mounted) return;
    await context.read<LibraryController>().renameDocument(doc.id, confirmed);
  }

  Future<void> _onDelete(ScannedDocument doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Document?'),
        content: Text(
          'Permanently delete "${doc.title}" from your local archive? This cannot be undone.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('btn-cancel-delete'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('btn-confirm-delete'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await context.read<LibraryController>().deleteDocument(doc.id);
    if (!mounted) return;
    widget.onDeleted();
  }

  Future<void> _removeBrokenEntry(String id) async {
    await context.read<LibraryController>().deleteDocument(id);
    if (!mounted) return;
    widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();
    final doc = library.getById(widget.documentId);
    final scheme = Theme.of(context).colorScheme;

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document')),
        body: _MissingFileView(
          message: 'This document could not be found in your library.',
          onRemove: widget.onDeleted,
          buttonLabel: 'Back to Library',
        ),
      );
    }

    final fileExists = File(doc.pdfPath).existsSync();
    final totalPages = _totalPages ?? doc.pageCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          doc.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (fileExists) ...[
            IconButton(
              key: const ValueKey('btn-viewer-share'),
              tooltip: 'Share PDF',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _onShare(doc),
            ),
            IconButton(
              key: const ValueKey('btn-viewer-export'),
              tooltip: 'Export to Folder',
              icon: const Icon(Icons.drive_file_move_outlined),
              onPressed: () => _onExportToFolder(doc),
            ),
            PopupMenuButton<String>(
              key: const ValueKey('btn-viewer-more'),
              onSelected: (action) {
                if (action == 'rename') _onRename(doc);
                if (action == 'delete') _onDelete(doc);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  key: ValueKey('menu-rename'),
                  value: 'rename',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Rename'),
                  ),
                ),
                PopupMenuItem(
                  key: ValueKey('menu-delete'),
                  value: 'delete',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline_rounded),
                    title: Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: !fileExists
            ? _MissingFileView(
                message:
                    'The PDF file for "${doc.title}" is missing or unreadable on disk.',
                buttonLabel: 'Remove from Library',
                onRemove: () => _removeBrokenEntry(doc.id),
              )
            : Stack(
                children: [
                  Positioned.fill(
                    child: widget.pdfSurfaceBuilder != null
                        ? widget.pdfSurfaceBuilder!(
                            context,
                            doc.pdfPath,
                            (page, total) {
                              if (!mounted) return;
                              setState(() {
                                _currentPage = page;
                                _totalPages = total;
                              });
                            },
                          )
                        : _DefaultPdfSurface(
                            pdfPath: doc.pdfPath,
                            onPageChanged: (page, total) {
                              if (!mounted) return;
                              setState(() {
                                _currentPage = page;
                                _totalPages = total;
                              });
                            },
                          ),
                  ),
                  if (totalPages > 1)
                    Positioned(
                      bottom: AppSpacing.gutterLg,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          key: const ValueKey('viewer-page-indicator'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterLg,
                            vertical: AppSpacing.gutterSm,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.inverseSurface.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(AppRadii.full),
                          ),
                          child: Text(
                            'Page $_currentPage of $totalPages',
                            style: AppTypography.monoBadge(
                              scheme.onInverseSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _DefaultPdfSurface extends StatefulWidget {
  const _DefaultPdfSurface({
    required this.pdfPath,
    required this.onPageChanged,
  });

  final String pdfPath;
  final void Function(int currentPage, int totalPages) onPageChanged;

  @override
  State<_DefaultPdfSurface> createState() => _DefaultPdfSurfaceState();
}

class _DefaultPdfSurfaceState extends State<_DefaultPdfSurface> {
  late final PdfController _controller;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _controller = PdfController(
      document: PdfDocument.openFile(widget.pdfPath),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<PdfPageImage?> _renderHighResPage(PdfPage page) {
    // Supersample up to 2400px width in lossless PNG so fine printed text
    // remains crisp both at default fit and while zoomed in.
    final targetWidth = (page.width * 3.5).clamp(1400.0, 2400.0);
    final scale = targetWidth / page.width;
    return page.render(
      width: targetWidth,
      height: page.height * scale,
      format: PdfPageImageFormat.png,
      backgroundColor: '#FFFFFF',
    );
  }

  @override
  Widget build(BuildContext context) {
    return PdfView(
      controller: _controller,
      scrollDirection: Axis.vertical,
      pageSnapping: false,
      renderer: _renderHighResPage,
      onDocumentLoaded: (document) {
        _totalPages = document.pagesCount;
        widget.onPageChanged(1, _totalPages);
      },
      onPageChanged: (page) {
        widget.onPageChanged(page, _totalPages);
      },
      builders: PdfViewBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        pageLoaderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutterXl),
            child: Text(
              'Unable to render PDF: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class _RenameDocumentDialog extends StatefulWidget {
  const _RenameDocumentDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_RenameDocumentDialog> createState() => _RenameDocumentDialogState();
}

class _RenameDocumentDialogState extends State<_RenameDocumentDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename Document'),
      content: TextField(
        key: const ValueKey('rename-input'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'File Title',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('btn-confirm-rename'),
          onPressed: () {
            final trimmed = _controller.text.trim();
            if (trimmed.isEmpty) {
              setState(() => _errorText = 'Title cannot be empty');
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

class _MissingFileView extends StatelessWidget {
  const _MissingFileView({
    required this.message,
    required this.buttonLabel,
    required this.onRemove,
  });

  final String message;
  final String buttonLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutterXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 48,
              color: scheme.error,
            ),
            const SizedBox(height: AppSpacing.gutterLg),
            Text(
              message,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.gutterXl),
            FilledButton(
              key: const ValueKey('btn-remove-broken'),
              onPressed: onRemove,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
