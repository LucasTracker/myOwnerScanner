import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:my_own_scanner/features/library/documents_screen.dart';
import 'package:my_own_scanner/features/library/empty_scans_screen.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:provider/provider.dart';

/// Top-level Home destination switching between [EmptyScansScreen] and
/// [DocumentsScreen] based on live archive state.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onDocumentTap,
    required this.onCaptureFirstPage,
  });

  final void Function(ScannedDocument document) onDocumentTap;
  final VoidCallback onCaptureFirstPage;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();

    if (library.isLoading && !library.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    if (library.isEmpty) {
      return EmptyScansScreen(onCaptureFirstPage: onCaptureFirstPage);
    }

    return DocumentsScreen(
      documents: library.documents,
      onDocumentTap: onDocumentTap,
    );
  }
}
