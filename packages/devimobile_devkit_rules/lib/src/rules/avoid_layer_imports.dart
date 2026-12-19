import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:devimobile_devkit_rules/src/layer_imports_config.dart';

/// Reports imports and exports of the packages that are set under
/// `layer_imports` in `analysis_options.yaml` from the `domain` folders of
/// the features.
///
/// A feature is a folder directly inside `features_dir`, and its `domain`
/// folder holds every file under `<features_dir>/<feature>/domain/`. The rule
/// does nothing without configuration.
class AvoidLayerImports extends AnalysisRule {
  /// Creates the rule.
  AvoidLayerImports()
    : super(
        name: 'avoid_layer_imports',
        description:
            'The domain folders of the features do not import the packages '
            'that are forbidden to them.',
      );

  /// The reported diagnostic.
  static const code = LintCode(
    'avoid_layer_imports',
    "Import of a package that the domain layer must not use ('{0}').",
    correctionMessage:
        'Move this code out of the domain folder, or depend on an abstraction '
        'defined in the domain instead.',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final root = context.package?.root;
    if (root == null) return;
    final file = context.definingUnit.file;
    // Resolved results give a session for `package:` includes; parsed results
    // (no library element) skip those includes.
    final session = context.definingUnit.unit.declaredFragment?.element.session;
    final settings = layerImportsFor(file, session: session);
    if (settings == null || settings.domainForbidden.isEmpty) return;
    if (!_isInDomain(file, root.path, settings.featuresDir)) return;
    final visitor = _Visitor(this, settings.domainForbidden);
    registry
      ..addImportDirective(this, visitor)
      ..addExportDirective(this, visitor);
  }

  /// Whether [file], in the package at [rootPath], is in the `domain` folder
  /// of a feature: `<featuresDir>/<feature>/domain/...`.
  static bool _isInDomain(File file, String rootPath, String featuresDir) {
    final context = file.provider.pathContext;
    final prefix = '$rootPath${context.separator}';
    if (!file.path.startsWith(prefix)) return false;
    final relative = context.split(file.path.substring(prefix.length));
    final features = context
        .split(context.normalize(featuresDir))
        .where((segment) => segment.isNotEmpty && segment != '.')
        .toList();
    // The features folder, one feature, `domain` and at least the file.
    if (relative.length < features.length + 3) return false;
    for (var i = 0; i < features.length; i++) {
      if (relative[i] != features[i]) return false;
    }
    return relative[features.length + 1] == 'domain';
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.prefixes);

  final AvoidLayerImports rule;
  final List<String> prefixes;

  @override
  void visitImportDirective(ImportDirective node) => _check(node);

  @override
  void visitExportDirective(ExportDirective node) => _check(node);

  void _check(NamespaceDirective directive) {
    _checkUri(directive.uri);
    // Conditional URIs (`if (dart.library.io) '…'`) are checked too.
    for (final configuration in directive.configurations) {
      _checkUri(configuration.uri);
    }
  }

  void _checkUri(StringLiteral literal) {
    final uri = literal.stringValue;
    if (uri == null || !prefixes.any(uri.startsWith)) {
      return;
    }
    rule.reportAtNode(literal, arguments: [uri]);
  }
}
