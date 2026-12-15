import 'package:devimobile_devkit_cli/devimobile_devkit_cli.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('an invalid workspace glob is a DevkitException naming the glob', () {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - 'packages/[abc'
''');

    expect(
      () => Workspace.discover(root),
      throwsA(
        isA<DevkitException>()
            .having((e) => e.message, 'message', contains('packages/[abc'))
            .having(
              (e) => e.message,
              'message',
              startsWith('pubspec.yaml: workspace'),
            ),
      ),
    );
  });

  test(
    'an invalid workspace glob is reported as a configuration error',
    () async {
      final root = tempDir();
      writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - 'packages/[abc'
''');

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
      expect(err.toString(), contains('packages/[abc'));
    },
  );

  test('a valid glob still finds members alongside an explicit member', () {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', '''
name: root
workspace:
  - packages/*
  - tools/c
''');
    writeFile(root, 'packages/a/pubspec.yaml', memberPubspec('a'));
    writeFile(root, 'packages/b/pubspec.yaml', memberPubspec('b'));
    writeFile(root, 'tools/c/pubspec.yaml', memberPubspec('c'));

    final workspace = Workspace.discover(root);
    final names = workspace.packages.map((p) => p.name).toList();

    expect(names, containsAll(['a', 'b', 'c']));
  });
}
