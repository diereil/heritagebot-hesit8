
// HERITAGEBOT - INTEGRATION TEST INT-038
//
// Proponent: AI Knowledge Base / System Team
// Module: Database Backup + Cloud Database
// Description: Back up application records
//
// Expected:
// 1. backupAttempted = true
// 2. backupOutcomeRecorded = true
//
// Real SystemSettingsService.createDatabaseBackup().
// In-memory Firebase and temporary device storage.
// No production lib/ changes.

// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:heritagebot/services/system_settings_service.dart';

import '../support/admin_operations_flow.dart';

// Test-only replacement for device storage.
class FakeBackupPathProvider extends PathProviderPlatform {
  FakeBackupPathProvider(this.rootPath);

  final String rootPath;

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return rootPath;
  }

  @override
  Future<String?> getApplicationSupportPath() async {
    return rootPath;
  }

  @override
  Future<String?> getTemporaryPath() async {
    return rootPath;
  }

  @override
  Future<String?> getDownloadsPath() async {
    return rootPath;
  }
}

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();
  });

  test(
    'INT-038 - Back up application records',
    () async {
      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      // STEP 2: Seed records into real Firestore API.
      await FirebaseFirestore.instance
          .collection('heritage_sites')
          .doc('int038-fort')
          .set({
        'id': 'int038-fort',
        'name': 'INT-038 Fort San Pedro',
        'location': 'Cebu City',
        'isActive': true,
      });

      await FirebaseFirestore.instance
          .collection('community_submissions')
          .doc('int038-submission')
          .set({
        'id': 'int038-submission',
        'contributorId': 'int038-contributor',
        'title': 'INT-038 Backup Test Story',
        'status': 'pending',
      });

      // STEP 3: Redirect file storage to a temp folder.
      final temporaryDirectory =
          await Directory.systemTemp.createTemp(
        'heritagebot-int038-',
      );

      final originalPathProvider =
          PathProviderPlatform.instance;

      PathProviderPlatform.instance =
          FakeBackupPathProvider(
        temporaryDirectory.path,
      );

      try {
        // STEP 4: Call the actual backup service.
        final settingsService =
            SystemSettingsService();

        final result =
            await settingsService.createDatabaseBackup()
                .timeout(
          const Duration(seconds: 30),
        );

        // STEP 5: Verify backup artifact.
        final backupFile = File(result.filePath);

        final fileExists = await backupFile.exists();

        final contents = fileExists
            ? await backupFile.readAsString()
            : '';

        Object? decodedBackup;

        if (contents.trim().isNotEmpty) {
          decodedBackup = jsonDecode(contents);
        }

        final backupAttempted =
            result.filePath.trim().isNotEmpty &&
            result.fileName.trim().isNotEmpty &&
            fileExists &&
            contents.trim().isNotEmpty &&
            decodedBackup != null;

        // STEP 6: Read recorded system settings.
        final settings =
            await settingsService.getSettings();

        final backupOutcomeRecorded =
            settings.lastBackupAtMillis != null &&
            settings.lastBackupAtMillis! > 0 &&
            settings.lastBackupFileName ==
                result.fileName &&
            settings.lastBackupRecordCount ==
                result.recordCount &&
            result.recordCount > 0;

        final observed = <String, Object?>{
          'backupAttempted': backupAttempted,
          'backupOutcomeRecorded':
              backupOutcomeRecorded,
        };

        printOnFailure(
          'INT-038 observed=$observed\n'
          'Backup Path=${result.filePath}\n'
          'Backup File=${result.fileName}\n'
          'Record Count=${result.recordCount}\n'
          'File Exists=$fileExists\n'
          'Backup Bytes=${contents.length}\n'
          'Last Backup=${settings.lastBackupAtMillis}\n'
          'Recorded Filename='
          '${settings.lastBackupFileName}',
        );

        // ORIGINAL EXPECTED RESULTS
        expect(
          observed['backupAttempted'],
          equals(true),
          reason:
              'INT-038: Backup must create '
              'a readable database export.',
        );

        expect(
          observed['backupOutcomeRecorded'],
          equals(true),
          reason:
              'INT-038: Backup outcome must '
              'be recorded in system settings.',
        );
      } finally {
        PathProviderPlatform.instance =
            originalPathProvider;

        if (await temporaryDirectory.exists()) {
          await temporaryDirectory.delete(
            recursive: true,
          );
        }
      }
    },
  );
}
