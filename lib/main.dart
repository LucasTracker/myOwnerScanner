import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/app.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/features/scan/scanner_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sharedPrefs = await SharedPreferences.getInstance();
  final preferences = AppPreferencesService(sharedPrefs);
  final database = DocumentDatabase();
  final fileArchive = FileArchiveService();
  final safExport = SafExportService();
  final scannerService = ScannerService();

  runApp(
    MyOwnScannerApp(
      preferences: preferences,
      database: database,
      fileArchive: fileArchive,
      safExport: safExport,
      scannerService: scannerService,
    ),
  );
}
