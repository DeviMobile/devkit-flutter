import 'package:devimobile_devkit_rules/src/rules/avoid_material_colors.dart';
import 'package:devimobile_devkit_rules/src/rules/avoid_ui_string_literals.dart';
import 'package:test/test.dart';

import 'support.dart';

/// Local stand-ins for Material widgets and colors.
const _materialCode = '''
class Colors {
  static const blue = 0xFF2196F3;
  static const transparent = 0x00000000;
}
class IconButton {
  const IconButton({String? tooltip});
}
const a = Colors.blue;
const b = Colors.transparent;
const c = IconButton(tooltip: 'Add');
''';

/// A local stand-in for a Cupertino widget with `semanticLabel`.
const _cupertinoCode = '''
class Icon {
  const Icon({String? semanticLabel});
}
const a = Icon(semanticLabel: 'Close');
''';

void main() {
  group('material_ui', () {
    final colors = RuleTester(
      AvoidMaterialColors.new,
      packageName: 'material_ui',
    );

    test('reports Colors.blue and not Colors.transparent', () async {
      await colors.expectLints(_materialCode, ['Colors.blue']);
    });
  });

  group('material_ui strings', () {
    final strings = RuleTester(
      AvoidUiStringLiterals.new,
      packageName: 'material_ui',
    );

    test('reports IconButton(tooltip: literal)', () async {
      await strings.expectLints(_materialCode, ["'Add'"]);
    });
  });

  group('cupertino_ui strings', () {
    final strings = RuleTester(
      AvoidUiStringLiterals.new,
      packageName: 'cupertino_ui',
    );

    test('reports semanticLabel literal', () async {
      await strings.expectLints(_cupertinoCode, ["'Close'"]);
    });
  });

  group('material_ui_extras', () {
    final colors = RuleTester(
      AvoidMaterialColors.new,
      packageName: 'material_ui_extras',
    );
    final strings = RuleTester(
      AvoidUiStringLiterals.new,
      packageName: 'material_ui_extras',
    );

    test('reports no Colors member', () async {
      await colors.expectNone(_materialCode);
    });

    test('reports no string literal', () async {
      await strings.expectNone(_materialCode);
    });
  });
}
