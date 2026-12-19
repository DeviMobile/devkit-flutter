import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/package_config_file_builder.dart';
import 'package:devimobile_devkit_rules/src/rules/avoid_layer_imports.dart';
import 'package:test/test.dart';

const _code = '''
// ignore_for_file: unused_import, duplicate_import
import '../../a/data/r.dart';
import '../../b/data/r.dart';
export 'package:mobile/features/a/data/r.dart';
import 'package:mobile/features/a/domain/e.dart';
import 'package:other_ui/data/x.dart';
import 'package:mobile/core/data/x.dart';
import 'package:mobile/features/b/data/r.dart' if (dart.library.io) 'package:mobile/features/a/data/r.dart';
''';

const _packageCode = '''
// ignore_for_file: unused_import, duplicate_import
import 'package:mobile/features/a/data/r.dart';
import 'package:mobile/features/b/data/r.dart' if (dart.library.io) 'package:mobile/features/a/data/r.dart';
''';

/// The snippets of [_code] that are reported, in order.
const _reported = [
  "'../../a/data/r.dart'",
  "'../../b/data/r.dart'",
  "'package:mobile/features/a/data/r.dart'",
  "'package:mobile/features/b/data/r.dart'",
  "'package:mobile/features/a/data/r.dart'",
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
    for (final path in [
      '/package/other_ui/lib/x.dart',
      '/package/other_ui/lib/data/x.dart',
    ]) {
      newFile(convertPath(path), '');
    }
    for (final path in [
      'lib/features/a/data/r.dart',
      'lib/features/b/data/r.dart',
      'lib/features/a/domain/e.dart',
      'lib/core/data/x.dart',
    ]) {
      newFile(convertPath('$testPackageRootPath/$path'), '');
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

  const presentation = 'lib/features/a/presentation/x.dart';

  test('reports imports and exports of the data folders', () async {
    tester.setOptions(_config);
    await tester.expectLintsAt(presentation, _code, _reported);
  });

  test('reports in a nested folder of a presentation', () async {
    tester.setOptions(_config);
    await tester.expectLintsAt(
      'lib/features/a/presentation/d/e/x.dart',
      _packageCode,
      [
        "'package:mobile/features/a/data/r.dart'",
        "'package:mobile/features/b/data/r.dart'",
        "'package:mobile/features/a/data/r.dart'",
      ],
    );
  });

  test('reports data imports even without forbidden domain packages', () async {
    tester.setOptions('''
devimobile_devkit_rules:
  layer_imports:
    domain_forbidden: []
''');
    await tester.expectLintsAt(presentation, _code, _reported);
  });

  test('reports nothing in the data folder or outside the features', () async {
    tester.setOptions(_config);
    await tester.expectNoneAt('lib/features/a/data/x.dart', _code);
    await tester.expectNoneAt('lib/core/x.dart', _packageCode);
  });

  test('reports nothing without configuration', () async {
    await tester.expectNoneAt(presentation, _code);
  });
}
