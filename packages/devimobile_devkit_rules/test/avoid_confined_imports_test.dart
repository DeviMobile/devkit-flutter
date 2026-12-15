import 'package:devimobile_devkit_rules/src/rules/avoid_confined_imports.dart';
import 'package:test/test.dart';

import 'support.dart';

const _code = '''
// ignore_for_file: unused_import
import 'package:other_ui/x.dart';
export 'package:other_ui/x.dart';
import 'package:other_ui/y.dart' if (dart.library.io) 'package:other_ui/z.dart';
''';

const _all = [
  "'package:other_ui/x.dart'",
  "'package:other_ui/x.dart'",
  "'package:other_ui/y.dart'",
  "'package:other_ui/z.dart'",
];

void _addOtherFiles(RuleTester tester) {
  for (final name in ['x', 'y', 'z']) {
    tester.addOtherPackageFile('lib/$name.dart', '');
  }
}

const _config = '''
devimobile_devkit_rules:
  confined_imports:
    prefixes: [package:other_ui/]
''';

void main() {
  group('avoid_confined_imports in an app package', () {
    final tester = RuleTester(AvoidConfinedImports.new, packageName: 'mobile');

    setUp(() => _addOtherFiles(tester));

    test('reports imports and exports, and conditional URIs', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectLints(_code, _all);
    });

    test('reports nothing without configuration', () async {
      await tester.expectNone(_code);
    });

    for (final yaml in [
      'devimobile_devkit_rules:\n  confined_imports: package:other_ui/\n',
      'devimobile_devkit_rules:\n  confined_imports:\n    prefixes: 3\n',
      'devimobile_devkit_rules:\n  confined_imports:\n    prefixes: [package:other_ui/, 3]\n',
    ]) {
      test('reports nothing for the invalid value $yaml', () async {
        tester.setAnalysisOptions(yaml);
        await tester.expectNone(_code);
      });
    }

    test('ignores imports with another prefix', () async {
      tester.setAnalysisOptions('''
devimobile_devkit_rules:
  confined_imports:
    prefixes: [package:third_ui/]
''');
      await tester.expectNone(_code);
    });

    test('reports nothing outside lib', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectNoneAt('test/a.dart', _code);
    });

    test('reports nothing in an allowed file or folder', () async {
      tester.setAnalysisOptions('''
devimobile_devkit_rules:
  confined_imports:
    prefixes: [package:other_ui/]
    allowed_files:
      - lib/gen/a.dart
      - lib/adapters/
''');
      await tester.expectNoneAt('lib/gen/a.dart', _code);
      await tester.expectNoneAt('lib/adapters/b.dart', _code);
    });

    test('reports in a file that is not allowed', () async {
      tester.setAnalysisOptions('''
devimobile_devkit_rules:
  confined_imports:
    prefixes: [package:other_ui/]
    allowed_files: [lib/gen/a.dart, lib/adapters/]
''');
      await tester.expectLints(_code, _all);
    });

    test('reads the configuration of an included file', () async {
      tester
        ..writeWorkspaceFile('analysis_options.yaml', _config)
        ..setAnalysisOptions('include: ../analysis_options.yaml');
      await tester.expectLints(_code, _all);
    });
  });

  group('avoid_confined_imports in an allowed package', () {
    final tester = RuleTester(AvoidConfinedImports.new, packageName: 'mobile');

    setUp(() => _addOtherFiles(tester));

    test('reports nothing', () async {
      tester.setAnalysisOptions('''
devimobile_devkit_rules:
  confined_imports:
    prefixes: [package:other_ui/]
    allowed_packages: [mobile]
''');
      await tester.expectNone(_code);
    });
  });

  group('avoid_confined_imports in a design system package', () {
    final tester = RuleTester(
      AvoidConfinedImports.new,
      packageName: 'design_system',
    );

    setUp(() => _addOtherFiles(tester));

    test('reports imports with the prefix', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectLints(_code, _all);
    });
  });
}
