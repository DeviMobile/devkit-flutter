import 'dart:io';

import 'package:devimobile_devkit_cli/devimobile_devkit_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

/// A workspace with one member `pkg`; the caller decides what `pkg` contains.
String _workspace() {
  final root = tempDir();
  writeFile(
    root,
    'pubspec.yaml',
    'name: ws\nenvironment:\n  sdk: ^3.13.0\nworkspace:\n  - pkg\n',
  );
  writeFile(root, 'pkg/pubspec.yaml', memberPubspec('pkg'));
  return root;
}

void main() {
  group('devkit test --jobs', () {
    for (final args in [
      ['--jobs', '0'],
      ['--jobs=-1'],
      ['--jobs', 'two'],
    ]) {
      test('rejects ${args.join(' ')} with a usage error', () async {
        final root = _workspace();
        final err = StringBuffer();
        final code = await runDevkit(
          ['test', ...args],
          workingDirectory: root,
          out: StringBuffer(),
          err: err,
        );
        expect(code, 64, reason: err.toString());
        expect(err.toString(), contains('--jobs must be a positive integer'));
      });
    }
  });

  group('devkit test .fvmrc check', () {
    test('fails with both versions and creates no devkit state', () async {
      final root = _workspace();
      writeFile(root, '.fvmrc', '{"flutter": "3.47.9"}');
      writeFile(root, 'pkg/test/a_test.dart', 'void main() {}\n');
      final err = StringBuffer();
      final code = await runDevkit(
        ['test'],
        workingDirectory: root,
        out: StringBuffer(),
        err: err,
        readVersion: () async => '3.41.0',
      );
      expect(code, 2, reason: err.toString());
      expect(err.toString(), contains('3.47.9'));
      expect(err.toString(), contains('3.41.0'));
      expect(
        Directory(p.join(root, 'pkg', '.dart_tool', 'devkit')).existsSync(),
        isFalse,
      );
    });
  });

  group('devkit test --no-fvm-check', () {
    test('does not read the Flutter version', () async {
      final root = _workspace();
      writeFile(root, '.fvmrc', '{"flutter": "3.47.9"}');
      var calls = 0;
      await runDevkit(
        ['test', '--no-fvm-check'],
        workingDirectory: root,
        out: StringBuffer(),
        err: StringBuffer(),
        readVersion: () async {
          calls++;
          return '3.41.0';
        },
      );
      expect(calls, 0);
    });
  });
}
