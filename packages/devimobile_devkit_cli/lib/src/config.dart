import 'package:devimobile_devkit_cli/src/errors.dart';
import 'package:glob/glob.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Coverage settings from the `devkit:` key of a `pubspec.yaml`.
///
/// ```yaml
/// devkit:
///   coverage:
///     exclude:
///       - '**/*.g.dart'
///     min: 80
///     all_files: true
/// ```
///
/// In the workspace root, `exclude` globs match paths relative to the root;
/// in a package they match paths relative to that package. Lists from the
/// root and the package add up; a package's `min` and `all_files` replace the
/// root's.
final class CoverageConfig {
  const CoverageConfig({this.exclude = const [], this.min, this.allFiles});

  /// Reads the `devkit:` key of a parsed pubspec. [source] names the file in
  /// error messages.
  factory CoverageConfig.fromPubspec(
    YamlMap pubspec, {
    required String source,
  }) {
    final devkit = pubspec['devkit'];
    if (devkit == null) {
      return const CoverageConfig();
    }
    final settings = _map(devkit, '$source: devkit', allowed: {'coverage'});
    final coverage = settings['coverage'];
    if (coverage == null) {
      return const CoverageConfig();
    }
    final map = _map(
      coverage,
      '$source: devkit.coverage',
      allowed: {'exclude', 'min', 'all_files'},
    );

    final exclude = <String>[];
    final rawExclude = map['exclude'];
    if (rawExclude != null) {
      if (rawExclude is! YamlList || rawExclude.any((e) => e is! String)) {
        throw DevkitException(
          '$source: devkit.coverage.exclude must be a list of glob strings',
        );
      }
      for (final pattern in rawExclude.cast<String>()) {
        try {
          Glob(pattern, context: p.posix);
        } on FormatException {
          throw DevkitException(
            '$source: devkit.coverage.exclude has an invalid glob "$pattern"',
          );
        }
        exclude.add(pattern);
      }
    }

    final rawMin = map['min'];
    if (rawMin != null &&
        (rawMin is! num || rawMin.isNaN || rawMin < 0 || rawMin > 100)) {
      throw DevkitException(
        '$source: devkit.coverage.min must be a number from 0 to 100',
      );
    }

    final rawAllFiles = map['all_files'];
    if (rawAllFiles != null && rawAllFiles is! bool) {
      throw DevkitException(
        '$source: devkit.coverage.all_files must be true or false',
      );
    }

    return CoverageConfig(
      exclude: List.unmodifiable(exclude),
      min: (rawMin as num?)?.toDouble(),
      allFiles: rawAllFiles as bool?,
    );
  }

  /// Glob patterns of files left out of coverage.
  final List<String> exclude;

  /// Minimum line coverage in percent, or `null` for no threshold.
  final double? min;

  /// Whether `devkit test --coverage` loads every library under `lib/`, so
  /// files without tests count as uncovered; `null` when not set.
  final bool? allFiles;

  static YamlMap _map(
    Object? value,
    String where, {
    required Set<String> allowed,
  }) {
    if (value is! YamlMap) {
      throw DevkitException('$where must be a map');
    }
    for (final key in value.keys) {
      if (!allowed.contains(key)) {
        throw DevkitException(
          '$where: unknown key "$key" (allowed: ${allowed.join(', ')})',
        );
      }
    }
    return value;
  }
}
