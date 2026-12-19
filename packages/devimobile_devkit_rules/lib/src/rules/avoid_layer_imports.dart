import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:devimobile_devkit_rules/src/layer_imports_config.dart';
import 'package:devimobile_devkit_rules/src/scope.dart';

/// Reports imports and exports that cross the layers of the features.
///
/// A feature is a folder directly inside `features_dir`. Under `layer_imports`
/// in `analysis_options.yaml`:
///
/// - the `domain` folder of each feature (`<feature>/domain/...`) must not
///   import the packages that are set under `domain_forbidden`;
/// - the `presentation` folder of each feature (`<feature>/presentation/...`)
///   must not import the `data` folder of any feature
///   (`<feature>/data/...`), whether by a relative URI or by a `package:`
///   URI of the package itself.
///
/// The rule does nothing without configuration.
class AvoidLayerImports extends AnalysisRule {
  /// Creates the rule.
  AvoidLayerImports()
    : super(
        name: 'avoid_layer_imports',
        description:
            'The domain folders of the features do not import the packages '
            'that are forbidden to them, and the presentation folders do not '
            'import the data folders of the features.',
      );

  /// The reported diagnostic.
  static const code = LintCode(
    'avoid_layer_imports',
    "Import that this layer must not use ('{0}').",
    correctionMessage:
        'Move this code out of the layer, or depend on an abstraction '
        'defined in the domain instead. A presentation folder must use the '
        'domain, not the data folder of a feature.',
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
    if (settings == null) return;
    final features = _featureSegments(file, settings.featuresDir);
    final relative = _segmentsUnder(file, root.path, file.path);
    final checkDomain =
        settings.domainForbidden.isNotEmpty &&
        _isInFolder(relative, features, 'domain');
    final checkData = _isInFolder(relative, features, 'presentation');
    if (!checkDomain && !checkData) return;
    final visitor = _Visitor(
      this,
      checkDomain ? settings.domainForbidden : const [],
      checkData
          ? _DataImports(
              file,
              root.path,
              packageNameOf(root.getFile('pubspec.yaml')),
              features,
            )
          : null,
    );
    registry
      ..addImportDirective(this, visitor)
      ..addExportDirective(this, visitor);
  }

  /// The segments of [featuresDir], relative to the package root.
  static List<String> _featureSegments(File file, String featuresDir) {
    final context = file.provider.pathContext;
    return context
        .split(context.normalize(featuresDir))
        .where((segment) => segment.isNotEmpty && segment != '.')
        .toList();
  }

  /// The segments of [path] relative to the package at [rootPath], or `null`
  /// when [path] is not in that package.
  static List<String>? _segmentsUnder(File file, String rootPath, String path) {
    final context = file.provider.pathContext;
    final prefix = '$rootPath${context.separator}';
    if (!path.startsWith(prefix)) return null;
    return context.split(path.substring(prefix.length));
  }

  /// Whether [relative] is a file in the [folder] of a feature:
  /// `<features>/<feature>/<folder>/...`.
  static bool _isInFolder(
    List<String>? relative,
    List<String> features,
    String folder,
  ) {
    // The features folder, one feature, the folder and at least the file.
    if (relative == null || relative.length < features.length + 3) return false;
    for (var i = 0; i < features.length; i++) {
      if (relative[i] != features[i]) return false;
    }
    return relative[features.length + 1] == folder;
  }
}

/// Finds the imports of a presentation file that point into the `data`
/// folder of a feature.
class _DataImports {
  _DataImports(this.file, this.rootPath, this.packageName, this.features);

  /// The presentation file that holds the imports.
  final File file;

  /// The path of the package root.
  final String rootPath;

  /// The name of the package, from its `pubspec.yaml`, or `null` if unknown.
  final String? packageName;

  /// The segments of the features folder, relative to the package root.
  final List<String> features;

  /// Whether the URI [uri] of an import or export leads into the `data`
  /// folder of a feature.
  bool call(String uri) {
    final context = file.provider.pathContext;
    final parsed = Uri.tryParse(uri);
    if (parsed == null) return false;
    final String target;
    if (parsed.scheme == 'package') {
      final name = packageName;
      final segments = parsed.pathSegments;
      if (name == null || segments.isEmpty || segments.first != name) {
        return false;
      }
      target = context.joinAll([rootPath, 'lib', ...segments.skip(1)]);
    } else if (parsed.hasScheme) {
      return false;
    } else {
      final directory = context.dirname(file.path);
      target = context.joinAll([directory, ...parsed.pathSegments]);
    }
    final relative = AvoidLayerImports._segmentsUnder(
      file,
      rootPath,
      context.normalize(target),
    );
    return AvoidLayerImports._isInFolder(relative, features, 'data');
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.prefixes, this.dataImports);

  final AvoidLayerImports rule;
  final List<String> prefixes;
  final _DataImports? dataImports;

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
    if (uri == null) return;
    final forbidden =
        prefixes.any(uri.startsWith) || (dataImports?.call(uri) ?? false);
    if (!forbidden) return;
    rule.reportAtNode(literal, arguments: [uri]);
  }
}
