import 'dart:io';

import 'package:devimobile_devkit_cli/src/all_files.dart';
import 'package:devimobile_devkit_cli/src/errors.dart';
import 'package:devimobile_devkit_cli/src/workspace.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late String root;

  Workspace workspace() => Workspace.discover(root);
  Package core() => workspace().packages.single;

  setUp(() {
    root = tempDir();
    writeFile(root, 'pubspec.yaml', '''
name: root
environment:
  sdk: ^3.13.0
workspace:
  - packages/core
devkit:
  coverage:
    exclude: ['**/*.g.dart']
''');
    writeFile(
      root,
      'packages/core/pubspec.yaml',
      memberPubspec(
        'core',
        extra: '''
devkit:
  coverage:
    exclude: ['lib/l10n/**']
''',
      ),
    );
    writeFile(root, 'packages/core/lib/core.dart', "part 'src/part.dart';\n");
    writeFile(
      root,
      'packages/core/lib/src/part.dart',
      "/// part of the API\npart of '../core.dart';\n",
    );
    writeFile(root, 'packages/core/lib/src/untested.dart', 'int f() => 1;\n');
    writeFile(root, 'packages/core/lib/src/model.g.dart', 'int g() => 1;\n');
    writeFile(root, 'packages/core/lib/l10n/en.dart', 'int h() => 1;\n');
    writeFile(root, 'packages/core/lib/README.md', '');
    writeFile(root, 'packages/core/test/core_test.dart', '');
  });

  test('libraries leave out parts and files excluded by root or package', () {
    expect(coveredLibraries(workspace(), core()), [
      'core.dart',
      'src/untested.dart',
    ]);
  });

  test('a package without lib/ has no libraries', () {
    Directory(p.join(root, 'packages/core/lib')).deleteSync(recursive: true);
    expect(coveredLibraries(workspace(), core()), isEmpty);
  });

  test('the test imports every library and has no tests', () {
    final file = writeAllFilesTest(workspace(), core());
    expect(file.path, p.join(root, 'packages/core/test', allFilesTestName));
    final source = file.readAsStringSync();
    expect(source, contains("import 'package:core/core.dart' as i0;"));
    expect(source, contains("import 'package:core/src/untested.dart' as i1;"));
    expect(source, contains('void main() {}'));
    expect(source, isNot(contains('test(')));
  });

  test('a test left by an earlier run is overwritten', () {
    writeAllFilesTest(workspace(), core());
    writeFile(root, 'packages/core/lib/src/later.dart', 'int k() => 1;\n');
    final source = writeAllFilesTest(workspace(), core()).readAsStringSync();
    expect(source, contains('package:core/src/later.dart'));
  });

  test('a file of the same name that devkit did not write is kept', () {
    writeFile(root, 'packages/core/test/$allFilesTestName', 'void main() {}');
    expect(
      () => writeAllFilesTest(workspace(), core()),
      throwsA(
        isA<DevkitException>().having(
          (e) => e.message,
          'message',
          contains('packages/core/test/$allFilesTestName exists'),
        ),
      ),
    );
    expect(
      File(p.join(root, 'packages/core/test', allFilesTestName))
          .readAsStringSync(),
      'void main() {}',
    );
  });

  test('a package setting replaces the root setting', () {
    writeFile(root, 'pubspec.yaml', '''
name: root
environment:
  sdk: ^3.13.0
workspace:
  - packages/core
devkit:
  coverage:
    all_files: true
''');
    expect(workspace().allFiles(core()), isTrue);
    writeFile(
      root,
      'packages/core/pubspec.yaml',
      memberPubspec(
        'core',
        extra: 'devkit:\n  coverage:\n    all_files: false\n',
      ),
    );
    expect(workspace().allFiles(core()), isFalse);
  });

  test('all_files is off when nobody sets it', () {
    expect(workspace().allFiles(core()), isFalse);
  });
}
