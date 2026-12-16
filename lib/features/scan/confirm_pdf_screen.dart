import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/router/app_router.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:my_own_scanner/features/scan/document_enhancer.dart';
import 'package:my_own_scanner/features/scan/high_res_pdf_builder.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

/// Post-capture review, filter selection, and export screen matching Stitch
/// `Scan — Edge Lock` (Step 2: Confirm PDF).
class ConfirmPdfScreen extends StatefulWidget {
  const ConfirmPdfScreen({
    super.key,
    required this.args,
    required this.onRescan,
    required this.onSaved,
    this.saveFeedbackDuration = const Duration(milliseconds: 550),
    this.nowProvider,
  });

  final ConfirmPdfArgs args;
  final VoidCallback onRescan;
  final VoidCallback onSaved;
  final Duration saveFeedbackDuration;
  final DateTime Function()? nowProvider;

  @override
  State<ConfirmPdfScreen> createState() => _ConfirmPdfScreenState();
}

class _ConfirmPdfScreenState extends State<ConfirmPdfScreen> {
  late final TextEditingController _titleController;
  bool _saving = false;
  bool _saved = false;
  late ScanFilter _selectedFilter;
  bool _renderingPreview = false;
  final Map<ScanFilter, Uint8List> _previewCache = {};
  Uint8List? _rawPreviewBytes;

  bool get _canFilter {
    final path = widget.args.previewImagePath;
    return path != null && path.isNotEmpty && File(path).existsSync();
  }

  @override
  void initState() {
    super.initState();
    final now = (widget.nowProvider ?? DateTime.now)();
    _titleController = TextEditingController(
      text: LibraryController.defaultTitleFor(now),
    );
    // Default to CamScanner-style Magic document enhancement when an image is available.
    _selectedFilter = _canFilter ? ScanFilter.magic : ScanFilter.original;
    if (_canFilter) {
      _renderPreviewForFilter(ScanFilter.magic);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _onSelectFilter(ScanFilter filter) async {
    if (_saving || _saved || filter == _selectedFilter) return;
    setState(() => _selectedFilter = filter);
    await _renderPreviewForFilter(filter);
  }

  Future<void> _renderPreviewForFilter(ScanFilter filter) async {
    if (filter == ScanFilter.original || _previewCache.containsKey(filter)) {
      return;
    }

    final previewPath = widget.args.previewImagePath;
    if (previewPath == null || !File(previewPath).existsSync()) return;

    setState(() => _renderingPreview = true);
    try {
      _rawPreviewBytes ??= await File(previewPath).readAsBytes();
      final enhanced = await DocumentEnhancer.enhanceBytes(
        _rawPreviewBytes!,
        filter,
        maxDimension: 1400,
      );
      if (!mounted) return;
      setState(() {
        _previewCache[filter] = enhanced;
        _renderingPreview = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _renderingPreview = false);
    }
  }

  Future<void> _onExportPressed() async {
    if (_saving || _saved) return;
    setState(() => _saving = true);

    try {
      var pdfPath = widget.args.sourcePdfPath;
      var thumbPath = widget.args.previewImagePath;

      // Apply selected non-original filter at full camera resolution and rebuild PDF.
      if (_selectedFilter != ScanFilter.original &&
          widget.args.sourceImagePaths.isNotEmpty) {
        final tempDir = await getTemporaryDirectory();
        final enhancedPaths = <String>[];
        for (var i = 0; i < widget.args.sourceImagePaths.length; i++) {
          final enhancedPath = await DocumentEnhancer.enhanceFile(
            sourcePath: widget.args.sourceImagePaths[i],
            filter: _selectedFilter,
            outputDir: tempDir,
            pageIndex: i,
          );
          enhancedPaths.add(enhancedPath);
        }
        pdfPath = await HighResPdfBuilder().buildFromImages(enhancedPaths);
        thumbPath = enhancedPaths.first;
      }

      if (!mounted) return;
      final library = context.read<LibraryController>();
      final outcome = await library.saveScannedDocument(
        title: _titleController.text,
        sourcePdfPath: pdfPath,
        sourceThumbnailPath: thumbPath,
        pageCount: widget.args.pageCount,
        now: (widget.nowProvider ?? DateTime.now)(),
      );

      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });

      if (outcome.exportWarning != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(outcome.exportWarning!)),
        );
      }

      if (widget.saveFeedbackDuration > Duration.zero) {
        await Future<void>.delayed(widget.saveFeedbackDuration);
      }
      if (!mounted) return;
      widget.onSaved();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save PDF: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pageLabel = widget.args.pageCount == 1
        ? '1 page'
        : '${widget.args.pageCount} pages';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('btn-confirm-back'),
          tooltip: 'Retake scan',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _saving ? null : widget.onRescan,
        ),
        title: const Text('Confirm PDF'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.pageMargin),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutterMd,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                ),
                child: Text(
                  '300 DPI · $pageLabel',
                  style: AppTypography.monoBadge(scheme.onSecondaryContainer),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.gutterMd,
            AppSpacing.pageMargin,
            AppSpacing.gutterLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.8),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _PreviewBody(
                        imagePath: widget.args.previewImagePath,
                        overrideBytes: _selectedFilter == ScanFilter.original
                            ? null
                            : _previewCache[_selectedFilter],
                      ),
                      if (_renderingPreview)
                        ColoredBox(
                          color: scheme.surface.withValues(alpha: 0.45),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_canFilter) ...[
                const SizedBox(height: AppSpacing.gutterMd),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in ScanFilter.values) ...[
                        ChoiceChip(
                          key: ValueKey('filter-${filter.name}'),
                          label: Text(filter.label),
                          selected: _selectedFilter == filter,
                          onSelected: (_saving || _saved)
                              ? null
                              : (_) => _onSelectFilter(filter),
                        ),
                        const SizedBox(width: AppSpacing.gutterSm),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.gutterLg),
              Text(
                'File Title',
                style: textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              TextField(
                key: const ValueKey('pdf-name-input'),
                controller: _titleController,
                enabled: !_saving && !_saved,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'Enter document title',
                ),
              ),
              const SizedBox(height: AppSpacing.gutterLg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('btn-rescan'),
                      onPressed: (_saving || _saved) ? null : widget.onRescan,
                      child: const Text('Rescan'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gutterMd),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      key: const ValueKey('btn-save-pdf'),
                      onPressed: (_saving || _saved) ? null : _onExportPressed,
                      icon: Icon(
                        _saved
                            ? Icons.check_circle_outline_rounded
                            : Icons.picture_as_pdf_outlined,
                        size: 20,
                      ),
                      label: Text(
                        _saved
                            ? 'Saved!'
                            : (_saving ? 'Saving...' : 'Export Page'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewBody extends StatelessWidget {
  const _PreviewBody({
    required this.imagePath,
    this.overrideBytes,
  });

  final String? imagePath;
  final Uint8List? overrideBytes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (overrideBytes != null) {
      return InteractiveViewer(
        child: Center(
          child: Image.memory(
            overrideBytes!,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        ),
      );
    }
    if (imagePath != null && imagePath!.isNotEmpty) {
      final file = File(imagePath!);
      if (file.existsSync()) {
        return InteractiveViewer(
          child: Center(
            child: Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _FallbackPreview(scheme: scheme),
            ),
          ),
        );
      }
    }
    return _FallbackPreview(scheme: scheme);
  }
}

class _FallbackPreview extends StatelessWidget {
  const _FallbackPreview({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.picture_as_pdf_outlined,
            size: 56,
            color: scheme.primary,
          ),
          const SizedBox(height: AppSpacing.gutterMd),
          Text(
            'PDF Ready to Archive',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
