import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('manifest menonaktifkan backup dan mengecualikan data aplikasi', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );

    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();

    expect(rules, contains('<cloud-backup>'));
    expect(rules, contains('<device-transfer>'));
    expect(rules, contains('<exclude domain="database" path="." />'));
    expect(rules, contains('<exclude domain="sharedpref" path="." />'));
  });

  test('pipeline rilis memakai obfuscation dan simbol terpisah', () {
    final workflow = File('../.github/workflows/week15-secure-ci.yml')
        .readAsStringSync();

    expect(workflow, contains('--obfuscate'));
    expect(workflow, contains('--split-debug-info=build/debug-info'));
    expect(workflow, contains('week15-debug-symbols'));
  });
}
