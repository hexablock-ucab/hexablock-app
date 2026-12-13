import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/rendering/onix/onix_colors.dart';
import 'package:hexablock_app/theme/design_tokens.g.dart';

/// One row of table 3.1 of the Ónix specification.
typedef _Row = ({
  String token,
  String base,
  String highlight,
  String ink,
  double inkContrast,
  String symbol,
  String sortLeft,
  String sortRight,
  String lineLeft,
  String lineRight,
  String outline,
  String anticipation,
});

const List<_Row> _table31 = [
  (
    token: 'tile-red',
    base: '#9c2f3f',
    highlight: '#cd5062',
    ink: '#f3eee4',
    inkContrast: 6.3,
    symbol: '#df949f',
    sortLeft: '#611d27',
    sortRight: '#3b1218',
    lineLeft: '#6d212c',
    lineRight: '#4e1820',
    outline: '#701926',
    anticipation: '#ca4457',
  ),
  (
    token: 'tile-orange',
    base: '#8a5e18',
    highlight: '#d28e22',
    ink: '#f3eee4',
    inkContrast: 4.9,
    symbol: '#e6b86f',
    sortLeft: '#4c340d',
    sortRight: '#342409',
    lineLeft: '#614211',
    lineRight: '#452f0c',
    outline: '#563909',
    anticipation: '#c58520',
  ),
  (
    token: 'tile-yellow',
    base: '#e4dccb',
    highlight: '#f0ece2',
    ink: '#15161a',
    inkContrast: 13.3,
    symbol: '#8f794a',
    sortLeft: '#caba99',
    sortRight: '#b19a6a',
    lineLeft: '#cfc1a3',
    lineRight: '#b7a174',
    outline: '#bb9c5b',
    anticipation: '#efeadf',
  ),
  (
    token: 'tile-green',
    base: '#294f2e',
    highlight: '#43874c',
    ink: '#f3eee4',
    inkContrast: 8.1,
    symbol: '#56a661',
    sortLeft: '#172b19',
    sortRight: '#101e11',
    lineLeft: '#1d3720',
    lineRight: '#142817',
    outline: '#102613',
    anticipation: '#3e7d46',
  ),
  (
    token: 'tile-cyan',
    base: '#3450a6',
    highlight: '#5d79cf',
    ink: '#f3eee4',
    inkContrast: 6.4,
    symbol: '#95a7de',
    sortLeft: '#22346c',
    sortRight: '#141e3f',
    lineLeft: '#253a77',
    lineRight: '#1a2853',
    outline: '#1d347b',
    anticipation: '#516fcb',
  ),
  (
    token: 'tile-violet',
    base: '#6b3f72',
    highlight: '#9d5ba8',
    ink: '#f3eee4',
    inkContrast: 7.0,
    symbol: '#bc92c3',
    sortLeft: '#3d2441',
    sortRight: '#29182b',
    lineLeft: '#4b2c50',
    lineRight: '#351f39',
    outline: '#47224d',
    anticipation: '#95549f',
  ),
];

/// Table 3.2: value, color, ink, contrast, ring and number size.
const List<(int, String, String, double, bool, double)> _table32 = [
  (2, '#e4dccb', '#15161a', 13.3, false, 0.62),
  (4, '#3450a6', '#f3eee4', 6.4, false, 0.62),
  (8, '#8a5e18', '#f3eee4', 4.9, false, 0.62),
  (16, '#294f2e', '#f3eee4', 8.1, false, 0.6),
  (32, '#9c2f3f', '#f3eee4', 6.3, false, 0.6),
  (64, '#6b3f72', '#f3eee4', 7.0, false, 0.6),
  (128, '#0a767c', '#f3eee4', 4.7, true, 0.5),
  (256, '#2f5be0', '#f3eee4', 4.9, true, 0.5),
  (512, '#b3206b', '#f3eee4', 5.4, true, 0.5),
  (1024, '#0b7a43', '#f3eee4', 4.7, true, 0.41),
  (2048, '#d9a62b', '#15161a', 8.1, true, 0.41),
  (4096, '#b83f0d', '#f3eee4', 4.8, true, 0.41),
  (8192, '#7a35d0', '#f3eee4', 5.6, true, 0.41),
  (16384, '#f8f0da', '#15161a', 15.9, true, 0.34),
];

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Color _token(String name) => Color(designColorsByTheme['dark']![name]!);

final OnixColors _colors = OnixColors.fromTokens(designColorsByTheme['dark']!);

void main() {
  test('should_derive_every_color_of_table_3_1_when_a_tile_color_is_given', () {
    for (final row in _table31) {
      final base = _token(row.token);

      expect(_hex(base), row.base, reason: row.token);
      expect(
        _hex(OnixColors.highlight(base)),
        row.highlight,
        reason: row.token,
      );
      expect(_hex(OnixColors.ink(base)), row.ink, reason: row.token);
      expect(
        OnixColors.contrast(OnixColors.ink(base), base),
        closeTo(row.inkContrast, 0.05),
        reason: row.token,
      );
      expect(_hex(OnixColors.symbol(base)), row.symbol, reason: row.token);
      expect(_hex(OnixColors.stackSideLeft(base)), row.sortLeft);
      expect(_hex(OnixColors.stackSideRight(base)), row.sortRight);
      expect(_hex(OnixColors.outlineSideLeft(base)), row.lineLeft);
      expect(_hex(OnixColors.outlineSideRight(base)), row.lineRight);
      expect(_hex(OnixColors.outline(base)), row.outline, reason: row.token);
      expect(_hex(OnixColors.anticipation(base)), row.anticipation);
    }
  });

  test(
    'should_reach_three_to_one_with_the_symbol_when_a_sort_tile_shows_it',
    () {
      for (final row in _table31) {
        final base = _token(row.token);

        expect(
          OnixColors.contrast(OnixColors.symbol(base), base),
          greaterThanOrEqualTo(3.05),
        );
      }
    },
  );

  test('should_treat_only_bone_as_light_when_the_six_tiles_are_compared', () {
    final light = [
      for (final row in _table31)
        if (OnixColors.isLight(_token(row.token))) row.token,
    ];

    expect(light, ['tile-yellow']);
  });

  test('should_engrave_the_number_with_a_lighter_or_darker_copy_when_a_tile_is_light_or_dark', () {
    expect(_hex(OnixColors.inkShadow(_token('tile-yellow'))), '#f5f3ed');
    expect(_hex(OnixColors.inkShadow(_token('tile-red'))), '#3e1319');
  });

  test('should_color_the_merge_tiles_of_table_3_2_when_a_value_doubles', () {
    for (final (value, color, ink, contrast, ring, size) in _table32) {
      final tile = _colors.mergeTile(value);

      expect(_hex(tile.color), color, reason: '$value');
      expect(_hex(OnixColors.ink(tile.color)), ink, reason: '$value');
      expect(
        OnixColors.contrast(OnixColors.ink(tile.color), tile.color),
        closeTo(contrast, 0.05),
      );
      expect(tile.lap >= 1, ring, reason: '$value');
      expect(tile.numberSize, size, reason: '$value');
      expect(_hex(tile.color), _hex(_token('merge-$value')), reason: '$value');
    }
  });

  test('should_keep_the_third_lap_when_an_endless_merge_game_passes_16384', () {
    final tile = _colors.mergeTile(32768);

    expect(tile.lap, 2);
    expect(_hex(tile.color), _hex(_token('merge-128')));
  });

  test('should_stand_out_on_the_well_when_a_tile_is_128_or_more', () {
    for (var value = 128; value <= 16384; value *= 2) {
      final color = _colors.mergeTile(value).color;

      expect(
        OnixColors.contrast(color, const Color(0xFF0B0C0E)),
        greaterThanOrEqualTo(3),
        reason: '$value on the well',
      );
    }
  });

  test('should_group_thousands_with_a_thin_space_when_a_merge_value_reaches_ten_thousand', () {
    expect(OnixColors.mergeLabel(2048), '2048');
    expect(OnixColors.mergeLabel(16384), '16 384');
    expect(OnixColors.mergeLabel(1048576), '1 048 576');
  });
}
