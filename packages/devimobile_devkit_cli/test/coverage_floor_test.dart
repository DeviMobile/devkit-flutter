import 'package:devimobile_devkit_cli/devimobile_devkit_cli.dart';
import 'package:test/test.dart';

import 'support.dart';

const _rootPubspec = '''
name: root
workspace:
  - packages/a
''';

void _writeMember(String root, String lcov) {
  writeFile(root, 'packages/a/pubspec.yaml', memberPubspec('a'));
  writeFile(root, 'packages/a/test/a_test.dart', '');
  writeFile(root, 'packages/a/coverage/lcov.info', lcov);
}

/// An lcov record with [found] lines, of which the first [hit] are hit.
String _lcov(int found, int hit) {
  final out = StringBuffer('SF:lib/a.dart\n');
  for (var line = 1; line <= found; line++) {
    out.writeln('DA:$line,${line <= hit ? 1 : 0}');
  }
  out.writeln('end_of_record');
  return out.toString();
}

Future<(int, String, String)> _run(String root, List<String> args) async {
  final out = StringBuffer();
  final err = StringBuffer();
  final code = await runDevkit(
    ['coverage', ...args],
    workingDirectory: root,
    out: out,
    err: err,
  );
  return (code, out.toString(), err.toString());
}

void main() {
  test('coverage is rounded down, not up, below the minimum', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root, _lcov(3, 2));

    final (code, out, _) = await _run(root, ['--min', '66.7']);

    expect(code, 1);
    expect(RegExp(r'66\.6%').allMatches(out), hasLength(2));
    expect(out, contains('66.7%'));
    expect(out, contains('BELOW MINIMUM'));
  });

  test('coverage exactly at the minimum after rounding down passes', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root, _lcov(3, 2));

    final (code, out, _) = await _run(root, ['--min', '66.6']);

    expect(code, 0);
    expect(RegExp(r'66\.6%\s+66\.6%\s+ok').hasMatch(out), isTrue, reason: out);
  });

  test('full and half coverage are shown with one decimal', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root, _lcov(3, 3));

    var (code, out, _) = await _run(root, []);
    expect(code, 0);
    expect(out, contains('100.0%'));

    _writeMember(root, _lcov(2, 1));
    (code, out, _) = await _run(root, []);
    expect(code, 0);
    expect(out, contains('50.0%'));
  });

  test('8999 of 10000 lines is shown as 89.9%, not 90.0%', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root, _lcov(10000, 8999));

    final (code, out, _) = await _run(root, ['--min', '90']);

    expect(code, 1);
    // The Minimum column also reads 90.0%, so check the Coverage cell only.
    expect(
      RegExp(r'8999/10000\s+89\.9%\s+90\.0%').hasMatch(out),
      isTrue,
      reason: out,
    );
  });

  test('no lines found shows a dash', () async {
    final root = tempDir();
    writeFile(root, 'pubspec.yaml', _rootPubspec);
    _writeMember(root, 'SF:lib/a.dart\nend_of_record\n');

    final (code, out, _) = await _run(root, []);

    expect(code, 0);
    expect(RegExp(r'\s-\s').hasMatch(out), isTrue, reason: out);
  });
}
