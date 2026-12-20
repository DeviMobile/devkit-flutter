import 'package:devimobile_devkit_rules/src/rules/prefer_design_system_widgets.dart';
import 'package:test/test.dart';

import 'support.dart';

const _code = '''
import 'package:flutter/material.dart';
late Widget icon;
final a = IconButton(icon: icon);
const b = Tooltip(message: 'Hi');
final c = SizedBox.square(dimension: 8);
final d = IconButton.new;
IconButton e = .new(icon: icon);
''';

const _all = [
  'IconButton(icon: icon)',
  "Tooltip(message: 'Hi')",
  'SizedBox.square(dimension: 8)',
  'IconButton.new',
  '.new(icon: icon)',
];

const _config = '''
devimobile_devkit_rules:
  widget_replacements:
    IconButton: AppIconButton
    Tooltip: AppTooltip
    SizedBox: AppBox
''';

void main() {
  group('prefer_design_system_widgets in an app package', () {
    final tester = RuleTester(
      PreferDesignSystemWidgets.new,
      packageName: 'mobile',
    );

    test('reports every construction of a mapped widget', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectLints(_code, _all);
    });

    test('names the widget and its replacement in the message', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectLints(
        "import 'package:flutter/material.dart';\n"
        'late Widget icon;\n'
        'final a = IconButton(icon: icon);\n',
        ['IconButton(icon: icon)'],
        messageContainsAll: const ['IconButton', 'AppIconButton'],
      );
    });

    test('reports a const and a named construction', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectLints(
        '''
import 'package:flutter/material.dart';
const a = Tooltip(message: 'Hi');
final b = SizedBox.square(dimension: 8);
''',
        ["Tooltip(message: 'Hi')", 'SizedBox.square(dimension: 8)'],
      );
    });

    test('reports nothing without configuration', () async {
      await tester.expectNone(_code);
    });

    test('reports nothing for a widget outside the map', () async {
      tester.setAnalysisOptions('''
devimobile_devkit_rules:
  widget_replacements:
    Tooltip: AppTooltip
''');
      await tester.expectLints(_code, ["Tooltip(message: 'Hi')"]);
    });

    test('reports nothing for a class with the same name', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectNone('''
class IconButton {
  const IconButton({Object? icon});
}
final a = IconButton(icon: 1);
final b = IconButton.new;
''');
    });

    test('reports nothing outside lib', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectNoneAt('test/a.dart', _code);
    });

    for (final yaml in [
      'devimobile_devkit_rules:\n  widget_replacements: IconButton\n',
      'devimobile_devkit_rules:\n  widget_replacements:\n    - IconButton\n',
      'devimobile_devkit_rules:\n  widget_replacements:\n    IconButton: 3\n',
      'devimobile_devkit_rules:\n  widget_replacements:\n    3: AppBox\n',
    ]) {
      test('reports nothing for the invalid value $yaml', () async {
        tester.setAnalysisOptions(yaml);
        await tester.expectNone(_code);
      });
    }

    test('reads the configuration of an included file', () async {
      tester
        ..writeWorkspaceFile('analysis_options.yaml', _config)
        ..setAnalysisOptions('include: ../analysis_options.yaml');
      await tester.expectLints(_code, _all);
    });

    test('takes the nearest configuration without merging maps', () async {
      tester
        ..writeWorkspaceFile('analysis_options.yaml', '''
devimobile_devkit_rules:
  widget_replacements:
    Tooltip: AppTooltip
''')
        ..setAnalysisOptions('''
include: ../analysis_options.yaml
devimobile_devkit_rules:
  widget_replacements:
    IconButton: AppIconButton
''');
      await tester.expectLints(_code, [
        'IconButton(icon: icon)',
        'IconButton.new',
        '.new(icon: icon)',
      ]);
    });
  });

  group('prefer_design_system_widgets in a design system package', () {
    final tester = RuleTester(
      PreferDesignSystemWidgets.new,
      packageName: 'design_system',
    );

    test('reports nothing', () async {
      tester.setAnalysisOptions(_config);
      await tester.expectNone(_code);
    });
  });
}
