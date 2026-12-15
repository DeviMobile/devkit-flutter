import 'dart:io';

import 'package:devimobile_devkit_cli/devimobile_devkit_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

const _rootPubspec = '''
name: root
workspace:
  - packages/a
''';

void main() {
  test(
    'an invalid exclude glob in the root pubspec is a config error',
    () async {
      final root = tempDir();
      writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - packages/a
devkit:
  coverage:
    exclude:
      - '[abc'
''');
      writeFile(root, 'packages/a/pubspec.yaml', memberPubspec('a'));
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
      expect(err.toString(), contains('pubspec.yaml'));
      expect(err.toString(), contains('[abc'));
    },
  );

  test(
    'an invalid exclude glob in a package pubspec names that package',
    () async {
      final root = tempDir();
      writeFile(root, 'pubspec.yaml', _rootPubspec);
      writeFile(
        root,
        'packages/a/pubspec.yaml',
        memberPubspec(
          'a',
          extra: 'devkit:\n  coverage:\n    exclude:\n      - "[abc"\n',
        ),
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
      expect(err.toString(), contains('[abc'));
    },
  );

  test('valid exclude globs are still accepted', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - packages/a
devkit:
  coverage:
    exclude:
      - '**/*.g.dart'
''');
    writeFile(
      root,
      'packages/a/pubspec.yaml',
      memberPubspec(
        'a',
        extra: 'devkit:\n  coverage:\n    exclude:\n      - "lib/gen/**"\n',
      ),
    );
    writeFile(root, 'packages/a/test/a_test.dart', '');
    writeFile(
      root,
      'packages/a/coverage/lcov.info',
      'SF:lib/a.dart\nDA:1,1\nend_of_record\n'
          'SF:lib/x.g.dart\nDA:1,0\nend_of_record\n'
          'SF:lib/gen/y.dart\nDA:1,0\nend_of_record\n',
    );

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 0, reason: err.toString());
    final lcov = File(p.join(root, 'coverage', 'lcov.info')).readAsStringSync();
    expect(lcov, contains('SF:packages/a/lib/a.dart'));
    expect(lcov, isNot(contains('x.g.dart')));
    expect(lcov, isNot(contains('lib/gen/y.dart')));
  });
}
