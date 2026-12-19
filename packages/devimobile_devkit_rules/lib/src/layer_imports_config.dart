import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:devimobile_devkit_rules/src/scope.dart';
import 'package:yaml/yaml.dart';

/// The key under [configKey] that configures the layer imports.
const layerImportsKey = 'layer_imports';

/// The folder of the features, relative to the package root, when
/// `features_dir` is not set.
const defaultFeaturesDir = 'lib/features';

/// The settings under [layerImportsKey]: the folder of the features and the
/// URI prefixes that the `domain` folder of each feature must not import.
typedef LayerImports = ({String featuresDir, List<String> domainForbidden});

/// Settings that forbid nothing; an invalid value gives them.
const LayerImports _nothingForbidden = (
  featuresDir: defaultFeaturesDir,
  domainForbidden: <String>[],
);

/// The layer imports that apply to [file], from the nearest
/// `analysis_options.yaml` and the files it includes (see [lookUpOptions]),
/// or `null` when none are configured.
LayerImports? layerImportsFor(File file, {AnalysisSession? session}) =>
    lookUpOptions(file, session, _readLayerImports);

final _layerCache =
    Expando<Map<String, ({(int, int) stamp, LayerImports? settings})>>();

LayerImports? _readLayerImports(File file) {
  try {
    final stamp = (file.modificationStamp, file.lengthSync);
    final cache = _layerCache[file.provider] ??= {};
    final cached = cache[file.path];
    if (cached != null && cached.stamp == stamp) return cached.settings;
    final settings = parseLayerImports(file.readAsStringSync());
    cache[file.path] = (stamp: stamp, settings: settings);
    return settings;
  } on FileSystemException {
    return null;
  }
}

/// Parses the content [yaml] of an `analysis_options.yaml` for
/// `devimobile_devkit_rules: layer_imports:`.
///
/// Returns `null` when the key is absent, so that an included file may
/// provide it. A present key with an invalid value (not a map, a
/// `features_dir` that is not a string, or a `domain_forbidden` that is not a
/// list of strings) gives settings that forbid nothing.
LayerImports? parseLayerImports(String yaml) {
  final Object? document;
  try {
    document = loadYaml(yaml);
  } on YamlException {
    return null;
  }
  if (document is! YamlMap) return null;
  final section = document[configKey];
  if (section is! YamlMap || !section.containsKey(layerImportsKey)) {
    return null;
  }
  final settings = section[layerImportsKey];
  if (settings is! YamlMap) return _nothingForbidden;
  final featuresDir = switch (settings['features_dir']) {
    null => defaultFeaturesDir,
    final String dir => dir,
    _ => null,
  };
  final forbidden = _stringList(settings['domain_forbidden']);
  if (featuresDir == null || forbidden == null) return _nothingForbidden;
  return (featuresDir: featuresDir, domainForbidden: forbidden);
}

/// The strings of [value]; an absent value gives none, and `null` is
/// returned when [value] is not a list of strings.
List<String>? _stringList(Object? value) => switch (value) {
  null => const [],
  YamlList() when value.every((item) => item is String) => [
    ...value.cast<String>(),
  ],
  _ => null,
};
