import 'package:devimobile_devkit_cli/src/table.dart';
import 'package:test/test.dart';

void main() {
  test('matches the example from the doc comment', () {
    final result = formatTable(
      ['Name', 'Qty'],
      [
        ['apple', '3'],
        ['kiwi', '12'],
      ],
      rightAligned: {1},
    );
    expect(result, 'Name   Qty\n-----  ---\napple    3\nkiwi    12');
  });

  test('right-aligned column is padded on the left', () {
    final result = formatTable(
      ['Item', 'Price'],
      [
        ['tea', '5'],
        ['cake', '120'],
      ],
      rightAligned: {1},
    );
    expect(result, 'Item  Price\n----  -----\ntea       5\ncake    120');
  });

  test('left-aligned column is padded on the right', () {
    final result = formatTable(
      ['Item', 'Price'],
      [
        ['tea', '5'],
        ['cake', '120'],
      ],
    );
    expect(result, 'Item  Price\n----  -----\ntea   5\ncake  120');
  });

  test('header wider than cells sets the column width', () {
    final result = formatTable(
      ['Fruit', 'N'],
      [
        ['fig', '7'],
      ],
      rightAligned: {1},
    );
    expect(result, 'Fruit  N\n-----  -\nfig    7');
  });

  test('short row treats missing cells as empty', () {
    final result = formatTable(
      ['A', 'B'],
      [
        ['x'],
      ],
    );
    expect(result, 'A  B\n-  -\nx');
  });

  test('short row with right-aligned column treats missing cell as empty', () {
    final result = formatTable(
      ['A', 'B'],
      [
        ['x'],
      ],
      rightAligned: {1},
    );
    expect(result, 'A  B\n-  -\nx');
  });

  test('row longer than header ignores extra cells', () {
    final result = formatTable(
      ['A', 'B'],
      [
        ['x', 'y', 'z'],
      ],
    );
    expect(result, 'A  B\n-  -\nx  y');
  });

  test('no rows yields only header and separator', () {
    final result = formatTable(['A', 'B'], []);
    expect(result, 'A  B\n-  -');
  });

  test('no output line ends with a space', () {
    final result = formatTable(
      ['Name', 'Qty', 'Note'],
      [
        ['apple', '3'],
        ['kiwi', '12', 'ripe   '],
        ['x', '', ''],
      ],
      rightAligned: {1},
    );
    for (final line in result.split('\n')) {
      expect(line, isNot(endsWith(' ')));
    }
  });
}
