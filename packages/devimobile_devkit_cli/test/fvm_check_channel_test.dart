import 'package:devimobile_devkit_cli/src/errors.dart';
import 'package:devimobile_devkit_cli/src/fvm_check.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  FlutterVersionReader version(String? value) =>
      () async => value;

  test('passes when a version pinned with a channel matches', () async {
    final root = tempDir();
    writeFile(root, '.fvmrc', '{"flutter": "3.47.9@beta"}');
    await checkFvm(root, readVersion: version('3.47.9'));
  });

  test('passes when a version pinned with stable matches', () async {
    final root = tempDir();
    writeFile(root, '.fvmrc', '{"flutter": "3.47.9@stable"}');
    await checkFvm(root, readVersion: version('3.47.9'));
  });

  test(
    'fails with the pinned value and actual version when they differ',
    () async {
      final root = tempDir();
      writeFile(root, '.fvmrc', '{"flutter": "3.47.9@beta"}');
      await expectLater(
        checkFvm(root, readVersion: version('3.41.0')),
        throwsA(
          isA<DevkitException>().having(
            (e) => e.message,
            'message',
            allOf(contains('3.47.9@beta'), contains('3.41.0')),
          ),
        ),
      );
    },
  );

  test('fails when flutter is not on PATH', () async {
    final root = tempDir();
    writeFile(root, '.fvmrc', '{"flutter": "3.47.9@beta"}');
    await expectLater(
      checkFvm(root, readVersion: version(null)),
      throwsA(
        isA<DevkitException>().having(
          (e) => e.message,
          'message',
          contains('no `flutter` on PATH'),
        ),
      ),
    );
  });
}
