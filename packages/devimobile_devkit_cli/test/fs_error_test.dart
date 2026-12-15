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
  test('an output path that is a directory is an environment error', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root);
    Directory(p.join(root, 'out')).createSync();

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage', '--output', 'out'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 2);
    expect(err.toString(), startsWith('devkit: '));
    expect(err.toString(), contains('out'));
  });

  test('an unreadable member pubspec is an environment error', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root);
    File(p.join(root, 'packages', 'a', 'pubspec.yaml'))
        .writeAsBytesSync([0xff, 0xfe]);

    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runDevkit(
      ['coverage'],
      workingDirectory: root,
      out: out,
      err: err,
    );

    expect(code, 2);
    expect(err.toString(), startsWith('devkit: '));
    expect(err.toString(), contains(p.join('packages', 'a', 'pubspec.yaml')));
  });
}
