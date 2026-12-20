import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:devimobile_devkit_rules/src/elements.dart';
import 'package:devimobile_devkit_rules/src/scope.dart';
import 'package:devimobile_devkit_rules/src/widget_replacements_config.dart';

/// Reports the Flutter widgets that have a design system replacement, which
/// are set under `widget_replacements` in `analysis_options.yaml`, such as
/// `IconButton` for `AppIconButton`.
///
/// Every construction of such a widget is reported: invocations, `const`
/// and named constructors, tear-offs and dot shorthands. The rule checks
/// only `lib/` and does nothing without configuration.
class PreferDesignSystemWidgets extends AnalysisRule {
  /// Creates the rule.
  PreferDesignSystemWidgets()
    : super(
        name: 'prefer_design_system_widgets',
        description:
            'Flutter widgets are replaced by the widgets of the design system.',
      );

  /// The reported diagnostic.
  static const code = LintCode(
    'prefer_design_system_widgets',
    "Flutter widget '{0}' is used instead of the design system's '{1}'.",
    correctionMessage: 'Use the design system widget instead.',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isChecked(context)) return;
    final file = context.definingUnit.file;
    // Resolved results give a session for `package:` includes; parsed results
    // (no library element) skip those includes.
    final session = context.definingUnit.unit.declaredFragment?.element.session;
    final replacements = widgetReplacementsFor(file, session: session);
    if (replacements == null || replacements.isEmpty) return;
    final visitor = _Visitor(this, replacements);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addConstructorReference(this, visitor)
      ..addDotShorthandConstructorInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.replacements);

  final PreferDesignSystemWidgets rule;
  final Map<String, String> replacements;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _check(node, node.constructorName.element);

  @override
  void visitConstructorReference(ConstructorReference node) =>
      _check(node, node.constructorName.element);

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _check(node, node.element);

  void _check(AstNode node, ConstructorElement? constructor) {
    final type = constructor?.enclosingElement;
    if (type == null || !isFromFlutter(type)) return;
    final name = type.name;
    if (name == null) return;
    final replacement = replacements[name];
    if (replacement == null) return;
    rule.reportAtNode(node, arguments: [name, replacement]);
  }
}
