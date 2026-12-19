import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/package_config_file_builder.dart';
import 'package:devimobile_devkit_rules/src/rules/avoid_layer_imports.dart';
import 'package:test/test.dart';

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

const _config = '''
devimobile_devkit_rules:
  layer_imports:
    domain_forbidden: [package:other_ui/]
''';

/// Analyses the rule at any path of the test package, which `RuleTester`
/// cannot do: it always analyses `lib/test.dart`.
class _Tester extends AnalysisRuleTest {
  _Tester() {
    rule = AvoidLayerImports();
  }

  late String _base;

  @override
  void writeTestPackageConfig2({
    PackageConfigFileBuilder? config,
    String? languageVersion,
  }) {
    final copy = (config ?? PackageConfigFileBuilder()).copy()
      ..add(
        name: 'other_ui',
        rootFolder: getFolder(convertPath('/package/other_ui')),
      );
    writePackageConfig2(
      testPackageRootPath,
      config: copy,
      languageVersion: languageVersion,
      packageName: 'mobile',
    );
  }

  @override
  void setUp() {
    super.setUp();
    newPubspecYamlFile(testPackageRootPath, 'name: mobile\n');
    for (final name in ['x', 'y', 'z']) {
      newFile(convertPath('/package/other_ui/lib/$name.dart'), '');
    }
    _base = getFile(_optionsPath).readAsStringSync();
  }

  String get _optionsPath =>
      convertPath('$testPackageRootPath/analysis_options.yaml');

  /// Sets [yaml] as the extra content of the test package's options.
  void setOptions(String yaml) => newFile(_optionsPath, '$_base\n$yaml');

  /// Writes [code] at [path], relative to the test package root.
  void writeAt(String path, String code) =>
      newFile(convertPath('$testPackageRootPath/$path'), code);

  /// Writes [content] to [path], relative to the workspace root (`/home`).
  void writeWorkspaceFile(String path, String content) =>
      newFile(convertPath('$workspaceRootPath/$path'), content);

  /// Expects the rule to report exactly at [snippets] in [code] written at
  /// [path], relative to the test package root.
  Future<void> expectLintsAt(String path, String code, List<String> snippets) {
    writeAt(path, code);
    var from = 0;
    final ranges = <(int, int)>[];
    for (final snippet in snippets) {
      final offset = code.indexOf(snippet, from);
      if (offset < 0) throw ArgumentError('Snippet not found: $snippet');
      ranges.add((offset, snippet.length));
      from = offset + 1;
    }
    return assertDiagnosticsInFile(convertPath('$testPackageRootPath/$path'), [
      for (final (offset, length) in ranges) lint(offset, length),
    ]);
  }

  /// Expects no diagnostics in [code] written at [path].
  Future<void> expectNoneAt(String path, String code) {
    writeAt(path, code);
    return assertNoDiagnosticsInFile(convertPath('$testPackageRootPath/$path'));
  }
}

void main() {
  late _Tester tester;

  setUp(() {
    tester = _Tester()..setUp();
  });

  tearDown(() => tester.tearDown());

  const domain = 'lib/features/a/domain/x.dart';

  test('reports imports, exports and conditional URIs in a domain', () async {
    tester.setOptions(_config);
    await tester.expectLintsAt(domain, _code, _all);
  });

  test('reports in a nested folder of a domain', () async {
    tester.setOptions(_config);
    await tester.expectLintsAt('lib/features/a/domain/d/x.dart', _code, _all);
  });

  test('reports nothing in the data or core layers', () async {
    tester.setOptions(_config);
    await tester.expectNoneAt('lib/features/a/data/x.dart', _code);
    await tester.expectNoneAt('lib/core/x.dart', _code);
  });

  test(
    'reports nothing in a folder of a feature that is not a domain',
    () async {
      tester.setOptions(_config);
      await tester.expectNoneAt('lib/features/a/b/domain/x.dart', _code);
      await tester.expectNoneAt('lib/features/domain/x.dart', _code);
    },
  );

  test('reports nothing for an import with another prefix', () async {
    tester.setOptions('''
devimobile_devkit_rules:
  layer_imports:
    domain_forbidden: [package:third_ui/]
''');
    await tester.expectNoneAt(domain, _code);
  });

  test('uses the features_dir that is set', () async {
    tester.setOptions('''
devimobile_devkit_rules:
  layer_imports:
    features_dir: lib/modules/
    domain_forbidden: [package:other_ui/]
''');
    await tester.expectNoneAt(domain, _code);
    await tester.expectLintsAt('lib/modules/a/domain/x.dart', _code, _all);
  });

  test('reports nothing without configuration', () async {
    await tester.expectNoneAt(domain, _code);
  });

  for (final yaml in [
    'devimobile_devkit_rules:\n  layer_imports: str\n',
    'devimobile_devkit_rules:\n  layer_imports:\n    domain_forbidden: 3\n',
    'devimobile_devkit_rules:\n  layer_imports:\n    domain_forbidden: [package:other_ui/, 3]\n',
    'devimobile_devkit_rules:\n  layer_imports:\n    features_dir: 3\n    domain_forbidden: [package:other_ui/]\n',
  ]) {
    test('reports nothing for the invalid value $yaml', () async {
      tester.setOptions(yaml);
      await tester.expectNoneAt(domain, _code);
    });
  }

  test('reads the configuration of an included file', () async {
    tester
      ..writeWorkspaceFile('analysis_options.yaml', _config)
      ..setOptions('include: ../analysis_options.yaml');
    await tester.expectLintsAt(domain, _code, _all);
  });
}
