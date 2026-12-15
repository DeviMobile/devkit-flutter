import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:devimobile_devkit_rules/src/confined_imports_config.dart';
import 'package:devimobile_devkit_rules/src/scope.dart';

/// Reports imports and exports of the confined packages, which are set under
/// `confined_imports` in `analysis_options.yaml`, from the packages and files
/// that are not allowed to use them.
///
/// The rule checks only `lib/` and does nothing without configuration.
class AvoidConfinedImports extends AnalysisRule {
  /// Creates the rule.
  AvoidConfinedImports()
    : super(
        name: 'avoid_confined_imports',
        description:
            'Confined packages are imported only by the packages and files '
            'that are allowed to.',
      );

  /// The reported diagnostic.
  static const code = LintCode(
    'avoid_confined_imports',
    "Import of a confined package ('{0}').",
    correctionMessage:
        'Use the package from an allowed package or file, or add this one '
        'to allowed_packages or allowed_files.',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!context.isInLibDir) return;
    final file = context.definingUnit.file;
    // Resolved results give a session for `package:` includes; parsed results
    // (no library element) skip those includes.
    final session = context.definingUnit.unit.declaredFragment?.element.session;
    final settings = confinedImportsFor(file, session: session);
    if (settings == null || settings.prefixes.isEmpty) return;
    final root = context.package?.root;
    if (root != null) {
      final name = packageNameOf(root.getFile('pubspec.yaml'));
      if (name != null && settings.allowedPackages.contains(name)) return;
      if (_isAllowedFile(file, root.path, settings.allowedFiles)) return;
    }
    final visitor = _Visitor(this, settings.prefixes);
    registry
      ..addImportDirective(this, visitor)
      ..addExportDirective(this, visitor);
  }

  /// Whether [file] is one of [allowedFiles], which are relative to the
  /// package at [rootPath]: an exact path, or a folder ending with `/`.
  static bool _isAllowedFile(
    File file,
    String rootPath,
    List<String> allowedFiles,
  ) {
    final context = file.provider.pathContext;
    final prefix = '$rootPath${context.separator}';
    if (!file.path.startsWith(prefix)) return false;
    final relative = file.path
        .substring(prefix.length)
        .replaceAll(context.separator, '/');
    return allowedFiles.any(
      (entry) =>
          entry.endsWith('/') ? relative.startsWith(entry) : relative == entry,
    );
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.prefixes);

  final AvoidConfinedImports rule;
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
