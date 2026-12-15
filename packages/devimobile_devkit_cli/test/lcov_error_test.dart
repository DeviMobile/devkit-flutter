import 'dart:io';

import 'package:devimobile_devkit_cli/devimobile_devkit_cli.dart';
import 'package:devimobile_devkit_cli/src/lcov.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('a malformed lcov.info is reported as an error', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - packages/a
''');
    writeFile(root, 'packages/a/pubspec.yaml', memberPubspec('a'));
    writeFile(root, 'packages/a/test/a_test.dart', '');
    writeFile(
      root,
      'packages/a/coverage/lcov.info',
      'SF:lib/a.dart\nDA:x,1\nend_of_record\n',
    );

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 2);
    expect(err.toString(), contains('packages/a/coverage/lcov.info'));
    expect(err.toString(), contains('DA:x,1'));
    expect(File(p.join(root, 'coverage', 'lcov.info')).existsSync(), isFalse);
    expect(() => parseLcov('SF:a\nDA:x,1\n'), throwsFormatException);
  });
}
