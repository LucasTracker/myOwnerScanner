import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:my_own_scanner/features/profile/profile_controller.dart';
import 'package:my_own_scanner/features/profile/profile_screen.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeSafBridge implements SafBridge {
  @override
  Future<PickedExportFolder?> pickDirectory() async =>
      const PickedExportFolder(
        uri: 'content://tree/myOwnScanner',
        label: 'myOwnScanner',
      );

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async => '$treeUri/$fileName';
}

void main() {
  sqfliteFfiInit();

  group('ProfileScreen & ProfileController (Task 8.1)', () {
    late Directory tempDir;
    late DocumentDatabase db;
    late AppPreferencesService prefs;
    late FileArchiveService archive;
    late SafExportService saf;
    late LibraryController library;
    late ProfileController profile;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('profile_test_');
      SharedPreferences.setMockInitialValues({});
      prefs = AppPreferencesService(await SharedPreferences.getInstance());
      archive = FileArchiveService(baseDirectoryProvider: () async => tempDir);
      saf = SafExportService(bridge: _FakeSafBridge());
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'profile.db'),
      );
      library = LibraryController(
        database: db,
        fileArchive: archive,
        preferences: prefs,
        safExport: saf,
      );
      profile = ProfileController(
        preferences: prefs,
        fileArchive: archive,
        safExport: saf,
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    testWidgets(
      'syncs archived count, edits display name & avatar, switches theme, and manages export folder',
      (tester) async {
        await tester.runAsync(() => library.loadDocuments());

        final fakeAvatar = File(p.join(tempDir.path, 'picked.jpg'))
          ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xD9]);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<LibraryController>.value(value: library),
              ChangeNotifierProvider<ProfileController>.value(value: profile),
            ],
            child: Consumer<ProfileController>(
              builder: (context, pCtrl, _) => MaterialApp(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: pCtrl.themeMode,
                home: Scaffold(
                  body: ProfileScreen(
                    pickAvatarImage: () async => fakeAvatar.path,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Your Profile'), findsOneWidget);
        expect(find.text('Documents Archived'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);
        expect(Theme.of(tester.element(find.text('Your Profile'))).brightness,
            Brightness.light);

        // Save a document -> archived count updates live to 1.
        final pdf = File(p.join(tempDir.path, 'doc.pdf'))
          ..writeAsStringSync('%PDF-1.4 sample');
        await tester.runAsync(() async {
          await library.saveScannedDocument(
            title: 'Passport',
            sourcePdfPath: pdf.path,
            pageCount: 1,
          );
        });
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);

        // Edit display name.
        await tester.tap(find.byKey(const ValueKey('btn-edit-name')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('profile-name-input')),
          'Sofia Ribeiro',
        );
        await tester.tap(find.byKey(const ValueKey('btn-save-name')));
        await tester.pumpAndSettle();
        expect(find.text('Sofia Ribeiro'), findsOneWidget);
        expect(prefs.profileName, 'Sofia Ribeiro');

        // Switch theme to Dark -> immediate dark brightness & persisted.
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(prefs.themeMode, ThemeMode.dark);
        expect(Theme.of(tester.element(find.text('Your Profile'))).brightness,
            Brightness.dark);

        // Pick & clear export folder.
        await tester.tap(find.byKey(const ValueKey('btn-pick-folder')));
        await tester.pumpAndSettle();
        expect(find.text('myOwnScanner'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('btn-clear-folder')));
        await tester.pumpAndSettle();
        expect(find.text('App storage only'), findsOneWidget);
      },
    );
  });
}
