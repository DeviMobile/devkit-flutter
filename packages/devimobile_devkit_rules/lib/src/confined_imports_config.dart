import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:devimobile_devkit_rules/src/scope.dart';
import 'package:yaml/yaml.dart';

/// The key under [configKey] that configures the confined imports.
const confinedImportsKey = 'confined_imports';

/// The settings under [confinedImportsKey]: the URI prefixes that are
/// confined, the packages and the files (relative to the package root, an
/// exact path or a folder ending with `/`) that may import them.
typedef ConfinedImports = ({
  List<String> prefixes,
  Set<String> allowedPackages,
  List<String> allowedFiles,
});

/// Settings that confine nothing; an invalid value gives them.
const ConfinedImports _nothingConfined = (
  prefixes: <String>[],
  allowedPackages: <String>{},
  allowedFiles: <String>[],
);

/// The confined imports that apply to [file], from the nearest
/// `analysis_options.yaml` and the files it includes (see [lookUpOptions]),
/// or `null` when none are configured.
ConfinedImports? confinedImportsFor(File file, {AnalysisSession? session}) =>
    lookUpOptions(file, session, _readConfinedImports);

final _confinedCache =
    Expando<Map<String, ({(int, int) stamp, ConfinedImports? settings})>>();

ConfinedImports? _readConfinedImports(File file) {
  try {
    final stamp = (file.modificationStamp, file.lengthSync);
    final cache = _confinedCache[file.provider] ??= {};
    final cached = cache[file.path];
    if (cached != null && cached.stamp == stamp) return cached.settings;
    final settings = parseConfinedImports(file.readAsStringSync());
    cache[file.path] = (stamp: stamp, settings: settings);
    return settings;
  } on FileSystemException {
    return null;
  }
}

/// Parses the content [yaml] of an `analysis_options.yaml` for
/// `devimobile_devkit_rules: confined_imports:`.
///
/// Returns `null` when the key is absent, so that an included file may
/// provide it. A present key with an invalid value (not a map, or a list
/// with something other than strings) gives settings that confine nothing.
ConfinedImports? parseConfinedImports(String yaml) {
  final Object? document;
  try {
    document = loadYaml(yaml);
  } on YamlException {
    return null;
  }
  if (document is! YamlMap) return null;
  final section = document[configKey];
  if (section is! YamlMap || !section.containsKey(confinedImportsKey)) {
    return null;
  }
  final settings = section[confinedImportsKey];
  if (settings is! YamlMap) return _nothingConfined;
  final prefixes = _stringList(settings['prefixes']);
  final packages = _stringList(settings['allowed_packages']);
  final files = _stringList(settings['allowed_files']);
  if (prefixes == null || packages == null || files == null) {
    return _nothingConfined;
  }
  return (
    prefixes: prefixes,
    allowedPackages: packages.toSet(),
    allowedFiles: files,
  );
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
