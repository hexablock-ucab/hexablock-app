import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/theme/design_tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Computes WCAG 2.x relative luminance of an opaque [Color].
double _relativeLuminance(Color c) {
  double linear(double channel) => channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
}

/// Computes WCAG 2.x contrast ratio between opaque [fg] and [bg].
double _contrastRatio(Color fg, Color bg) {
  final l1 = _relativeLuminance(fg);
  final l2 = _relativeLuminance(bg);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

Color _token(String theme, String name) {
  final value = designColorsByTheme[theme]?[name];
  expect(value, isNotNull, reason: 'Missing token "$name" in "$theme" theme');
  return Color(value!);
}

void main() {
  test('should_provide_onix_dark_tokens_when_generated_from_tokens_css', () {
    const expected = <String, int>{
      'bg': 0xFF0C0D0F,
      'bg-2': 0xFF1B1D21,
      'surface': 0xFF15171A,
      'surface-2': 0xFF1A1C20,
      'line': 0x17FFFFFF,
      'line-strong': 0x29FFFFFF,
      'cell-empty': 0xFF0B0C0E,
      'well': 0xFF0E0F11,
      'well-strong': 0xFF0A0B0C,
      'divider': 0x17FFFFFF,
      'scrim': 0x9E08090A,
      'scrim-opaque': 0xF90C0D0F,
      'text-disabled': 0xFF6E6B66,
      'tile-edge': 0x8C000000,
      'primary-text': 0xFFD6B983,
      'primary-light': 0xFFE2CCA2,
      'star': 0xFFD6B983,
      'ink-on-tile': 0xFF15161A,
      'ink-on-tile-cool': 0xFFF3EEE4,
      'text': 0xFFECEAE6,
      'text-muted': 0xFFA6A39C,
      'text-on-accent': 0xFF15161A,
      'primary': 0xFFF3EEE4,
      'primary-deep': 0xFFCFCCC5,
      'secondary': 0xFFD6B983,
      'success': 0xFFD6B983,
      'danger': 0xFFE07A62,
      'drop-valid': 0xFFF3EEE4,
      'drop-invalid': 0xFFE07A62,
      'drop-invalid-fill': 0x1AE07A62,
      'plate': 0xFF17191C,
      'plate-side-left': 0xFF0F1012,
      'plate-side-right': 0xFF0A0B0C,
      'icon-soft': 0xFF8C8881,
      'sheet-bottom': 0xFF121316,
      'toast-bg': 0xF015171A,
      'toast-border': 0x73D6B983,
      'chip-border': 0x6BD6B983,
      'tile-red': 0xFF9C2F3F,
      'tile-orange': 0xFF8A5E18,
      'tile-yellow': 0xFFE4DCCB,
      'tile-green': 0xFF294F2E,
      'tile-cyan': 0xFF3450A6,
      'tile-violet': 0xFF6B3F72,
      'merge-2': 0xFFE4DCCB,
      'merge-4': 0xFF3450A6,
      'merge-8': 0xFF8A5E18,
      'merge-16': 0xFF294F2E,
      'merge-32': 0xFF9C2F3F,
      'merge-64': 0xFF6B3F72,
      'merge-128': 0xFFE2D6BE,
      'merge-256': 0xFF2A47A0,
      'merge-512': 0xFF815611,
      'merge-1024': 0xFF214826,
      'merge-2048': 0xFF962636,
      'merge-4096': 0xFF65356D,
      'merge-8192': 0xFFE0D1B0,
      'merge-16384': 0xFF213F9A,
      'variant-lines': 0xFFECEAE6,
      'variant-fit': 0xFFECEAE6,
      'variant-sort': 0xFFECEAE6,
      'variant-merge': 0xFFECEAE6,
    };

    final dark = designColorsByTheme['dark']!;

    for (final entry in expected.entries) {
      expect(
        dark[entry.key],
        entry.value,
        reason: 'Dark token "${entry.key}" does not match Ónix spec',
      );
    }
  });

  test('should_provide_onix_light_tokens_when_generated_from_tokens_css', () {
    const expectedLight = <String, int>{
      'bg': 0xFFEEE9DF,
      'bg-2': 0xFFF7F3EC,
      'surface': 0xFFF8F5EF,
      'surface-2': 0xFFFBF9F5,
      'sheet-bottom': 0xFFF1ECE3,
      'line': 0x17000000,
      'line-strong': 0x29000000,
      'divider': 0x17000000,
      'text': 0xFF17181B,
      'primary-deep': 0xFF3A3B3F,
      'text-muted': 0xFF615E58,
      'primary': 0xFF17181B,
      'text-on-accent': 0xFFF3EEE4,
      'star': 0xFF7A5D26,
      'secondary': 0xFF7A5D26,
      'primary-text': 0xFF7A5D26,
      'success': 0xFF7A5D26,
      'danger': 0xFFB0452E,
      'drop-invalid': 0xFFB0452E,
      'scrim': 0xB3EEE9DF,
      'scrim-opaque': 0xF9EEE9DF,
      // Board, tray and tiles stay graphite in light theme (spec §14.1).
      'plate': 0xFF17191C,
      'cell-empty': 0xFF0B0C0E,
      'well': 0xFF0E0F11,
      'tile-red': 0xFF9C2F3F,
      'tile-yellow': 0xFFE4DCCB,
      'merge-2048': 0xFF962636,
    };

    final light = designColorsByTheme['light']!;

    for (final entry in expectedLight.entries) {
      expect(
        light[entry.key],
        entry.value,
        reason: 'Light token "${entry.key}" does not match Ónix spec',
      );
    }
  });

  test('should_meet_wcag_contrast_ratios_when_checking_dark_theme_tokens', () {
    final checks = <(String, Color, Color, double)>[
      ('text on bg', _token('dark', 'text'), _token('dark', 'bg'), 4.5),
      (
        'text-muted on bg',
        _token('dark', 'text-muted'),
        _token('dark', 'bg'),
        4.5,
      ),
      (
        'text-muted on surface-2',
        _token('dark', 'text-muted'),
        _token('dark', 'surface-2'),
        4.5,
      ),
      (
        'primary-deep on bg',
        _token('dark', 'primary-deep'),
        _token('dark', 'bg'),
        4.5,
      ),
      ('star/gold on bg', _token('dark', 'star'), _token('dark', 'bg'), 4.5),
      ('danger on bg', _token('dark', 'danger'), _token('dark', 'bg'), 4.5),
      (
        'drop-invalid on cell-empty',
        _token('dark', 'drop-invalid'),
        _token('dark', 'cell-empty'),
        3.0,
      ),
      (
        'text-on-accent on primary',
        _token('dark', 'text-on-accent'),
        _token('dark', 'primary'),
        4.5,
      ),
      (
        'icon-soft on well',
        _token('dark', 'icon-soft'),
        _token('dark', 'well'),
        3.0,
      ),
      (
        'text-disabled on bg',
        _token('dark', 'text-disabled'),
        _token('dark', 'bg'),
        3.0,
      ),
    ];

    for (final (label, fg, bg, minRatio) in checks) {
      final ratio = _contrastRatio(fg, bg);
      expect(
        ratio,
        greaterThanOrEqualTo(minRatio),
        reason: 'Dark contrast "$label" is ${ratio.toStringAsFixed(2)}:1',
      );
    }
  });

  test('should_meet_wcag_contrast_ratios_when_checking_light_theme_tokens', () {
    final checks = <(String, Color, Color, double)>[
      ('text on bg', _token('light', 'text'), _token('light', 'bg'), 4.5),
      (
        'text-muted on bg',
        _token('light', 'text-muted'),
        _token('light', 'bg'),
        4.5,
      ),
      (
        'text-muted on surface-2',
        _token('light', 'text-muted'),
        _token('light', 'surface-2'),
        4.5,
      ),
      (
        'text-muted on sheet-bottom',
        _token('light', 'text-muted'),
        _token('light', 'sheet-bottom'),
        4.5,
      ),
      (
        'primary-deep on bg',
        _token('light', 'primary-deep'),
        _token('light', 'bg'),
        4.5,
      ),
      ('star/gold on bg', _token('light', 'star'), _token('light', 'bg'), 4.5),
      ('danger on bg', _token('light', 'danger'), _token('light', 'bg'), 4.5),
      (
        'text-on-accent on primary',
        _token('light', 'text-on-accent'),
        _token('light', 'primary'),
        4.5,
      ),
    ];

    for (final (label, fg, bg, minRatio) in checks) {
      final ratio = _contrastRatio(fg, bg);
      expect(
        ratio,
        greaterThanOrEqualTo(minRatio),
        reason: 'Light contrast "$label" is ${ratio.toStringAsFixed(2)}:1',
      );
    }
  });

  test('should_keep_legible_tile_ink_contrast_when_rendering_tiles', () {
    final inkDark = _token('dark', 'ink-on-tile');
    final inkLight = _token('dark', 'ink-on-tile-cool');
    final tileTokens = [
      'tile-red',
      'tile-orange',
      'tile-yellow',
      'tile-green',
      'tile-cyan',
      'tile-violet',
      'merge-2',
      'merge-4',
      'merge-8',
      'merge-16',
      'merge-32',
      'merge-64',
      'merge-128',
      'merge-256',
      'merge-512',
      'merge-1024',
      'merge-2048',
      'merge-4096',
      'merge-8192',
      'merge-16384',
    ];

    for (final name in tileTokens) {
      final bg = _token('dark', name);
      final ink = _relativeLuminance(bg) > 0.4 ? inkDark : inkLight;
      final ratio = _contrastRatio(ink, bg);
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: 'Tile "$name" ink contrast is ${ratio.toStringAsFixed(2)}:1',
      );
    }
  });
}
