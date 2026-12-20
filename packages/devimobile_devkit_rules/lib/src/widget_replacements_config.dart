import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:devimobile_devkit_rules/src/scope.dart';
import 'package:yaml/yaml.dart';

/// The key under [configKey] that maps the Flutter widgets to their design
/// system replacements.
const widgetReplacementsKey = 'widget_replacements';

/// The widget replacements that apply to [file], from the nearest
/// `analysis_options.yaml` and the files it includes (see [lookUpOptions]),
/// or `null` when none are configured.
Map<String, String>? widgetReplacementsFor(
  File file, {
  AnalysisSession? session,
}) => lookUpOptions(file, session, _readWidgetReplacements);

final _replacementsCache =
    Expando<
      Map<String, ({(int, int) stamp, Map<String, String>? replacements})>
    >();

Map<String, String>? _readWidgetReplacements(File file) {
  try {
    final stamp = (file.modificationStamp, file.lengthSync);
    final cache = _replacementsCache[file.provider] ??= {};
    final cached = cache[file.path];
    if (cached != null && cached.stamp == stamp) return cached.replacements;
    final replacements = parseWidgetReplacements(file.readAsStringSync());
    cache[file.path] = (stamp: stamp, replacements: replacements);
    return replacements;
  } on FileSystemException {
    return null;
  }
}

/// Parses the content [yaml] of an `analysis_options.yaml` for
/// `devimobile_devkit_rules: widget_replacements:`.
///
/// Returns `null` when the key is absent, so that an included file may
/// provide it. A present key with an invalid value (not a map, or a key or
/// value that is not a string) gives an empty map, which replaces nothing.
Map<String, String>? parseWidgetReplacements(String yaml) {
  final Object? document;
  try {
    document = loadYaml(yaml);
  } on YamlException {
    return null;
  }
  if (document is! YamlMap) return null;
  final section = document[configKey];
  if (section is! YamlMap || !section.containsKey(widgetReplacementsKey)) {
    return null;
  }
  final settings = section[widgetReplacementsKey];
  if (settings is! YamlMap) return const {};
  final replacements = <String, String>{};
  for (final MapEntry(:key, value: replacement) in settings.entries) {
    if (key is! String || replacement is! String) return const {};
    replacements[key] = replacement;
  }
  return replacements;
}
