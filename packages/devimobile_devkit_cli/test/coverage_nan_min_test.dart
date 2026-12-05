import 'package:devimobile_devkit_cli/devimobile_devkit_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

const _rootPubspec = '''
name: root
workspace:
  - packages/a
''';

void _writeMember(String root) {
  writeFile(root, 'packages/a/pubspec.yaml', memberPubspec('a'));
  writeFile(root, 'packages/a/test/a_test.dart', '');
  writeFile(
    root,
    'packages/a/coverage/lcov.info',
    'SF:lib/a.dart\nDA:1,1\nend_of_record\n',
  );
}

void main() {
  test('--min NaN is a usage error', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root);

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage', '--min', 'NaN'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 64);
    expect(err.toString(), contains('--min must be a number from 0 to 100'));
  });

  test('--min 0 and --min 100 are still accepted', () async {
    for (final value in ['0', '100']) {
      final root = tempDir();
      writeFile(root, 'pubspec.yaml', _rootPubspec);
      _writeMember(root);

      final out = StringBuffer();
      final err = StringBuffer();
      final code = await runDevkit(
        ['coverage', '--min', value],
        workingDirectory: root,
        out: out,
        err: err,
      );

      expect(code, isNot(64), reason: 'min=$value: $err');
    }
  });

  test('min: .nan in the root pubspec is a config error', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - packages/a
devkit:
  coverage:
    min: .nan
''');
    _writeMember(root);

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 2);
    expect(err.toString(), contains('pubspec.yaml'));
    expect(err.toString(), contains('devkit.coverage.min'));
  });

  test('min: .nan in a package pubspec is a config error', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    writeFile(
      root,
      'packages/a/pubspec.yaml',
      memberPubspec('a', extra: 'devkit:\n  coverage:\n    min: .nan\n'),
    );
    writeFile(root, 'packages/a/test/a_test.dart', '');

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 2);
    expect(err.toString(), contains(p.join('packages', 'a', 'pubspec.yaml')));
    expect(err.toString(), contains('devkit.coverage.min'));
  });

  test('min 0 and 100 in pubspec are still accepted', () async {
    for (final value in ['0', '100']) {
      final root = tempDir();
      writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - packages/a
devkit:
  coverage:
    min: $value
''');
      _writeMember(root);

      final out = StringBuffer();
      final err = StringBuffer();
      final code = await runDevkit(
        ['coverage'],
        workingDirectory: root,
        out: out,
        err: err,
      );

      expect(code, 0, reason: 'root min=$value: $err');
    }
  });
}
