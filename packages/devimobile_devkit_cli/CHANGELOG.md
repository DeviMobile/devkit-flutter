# Changelog

## [0.1.2](https://github.com/DeviMobile/devkit-flutter/compare/devimobile_devkit_cli-v0.1.1...devimobile_devkit_cli-v0.1.2) (2026-12-15)


### Features

* **cli:** count files that no test loads with devkit.coverage.all_files ([#27](https://github.com/DeviMobile/devkit-flutter/issues/27)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))


### Bug Fixes

* **cli:** accept an .fvmrc version pinned together with its release channel ([#26](https://github.com/DeviMobile/devkit-flutter/issues/26)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))
* **cli:** never round coverage up to the minimum it misses ([#22](https://github.com/DeviMobile/devkit-flutter/issues/22)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))
* **cli:** reject NaN as a coverage minimum ([#20](https://github.com/DeviMobile/devkit-flutter/issues/20)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))
* **cli:** report a malformed lcov.info as an error instead of crashing ([#18](https://github.com/DeviMobile/devkit-flutter/issues/18)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))
* **cli:** report an invalid coverage exclude glob as a configuration error ([#19](https://github.com/DeviMobile/devkit-flutter/issues/19)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))
* **cli:** report an invalid workspace glob as a configuration error ([#24](https://github.com/DeviMobile/devkit-flutter/issues/24)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))
* **cli:** report file system errors as environment errors with exit code 2 ([#23](https://github.com/DeviMobile/devkit-flutter/issues/23)) ([c7b74c5](https://github.com/DeviMobile/devkit-flutter/commit/c7b74c54db8519be12b46663aaec08d7a845c22e))

## [0.1.1](https://github.com/DeviMobile/devkit-flutter/compare/devimobile_devkit_cli-v0.1.0...devimobile_devkit_cli-v0.1.1) (2026-11-13)


### Features

* **lints:** decide on lint rules of Dart SDK 3.14.0 ([#11](https://github.com/DeviMobile/devkit-flutter/issues/11)) ([e77247a](https://github.com/DeviMobile/devkit-flutter/commit/e77247a157243650be9d60f04849cca8bf865138))
* **lints:** decide on lint rules of Dart SDK 3.14.0 ([#12](https://github.com/DeviMobile/devkit-flutter/issues/12)) ([e77247a](https://github.com/DeviMobile/devkit-flutter/commit/e77247a157243650be9d60f04849cca8bf865138))

## 0.1.0

- Initial release: `devkit test` (workspace-wide tests with a per-package
  summary, results from the JSON report file, `.fvmrc` check) and
  `devkit coverage` (merged lcov with excludes and thresholds from the
  `devkit:` key of `pubspec.yaml`).
