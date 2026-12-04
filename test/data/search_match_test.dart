// The one substring rule the whole-app search shares (4 DEC 2026).

import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/data/search_match.dart';

void main() {
  group('searchTextContains', () {
    test('a plain substring still matches, ignoring case', () {
      expect(searchTextContains('Bufferbloat Test', 'bufferbloat'), isTrue);
      expect(searchTextContains('Bufferbloat Test', 'zzz'), isFalse);
    });

    test('a query typed as two words finds the one-word spelling', () {
      expect(searchTextContains('Bufferbloat Test', 'buffer bloat'), isTrue);
    });

    test('a query with a space finds the hyphenated spelling', () {
      expect(searchTextContains('Wi-Fi 7 (802.11be)', 'wifi 7'), isTrue);
      expect(searchTextContains('Wi-Fi 7 (802.11be)', 'wi fi 7'), isTrue);
    });

    test(
      'a single word does not match across a hyphen (wifi is not Wi-Fi)',
      () {
        expect(searchTextContains('Wi-Fi 7', 'wifi'), isFalse);
      },
    );

    test('a short query never uses the fallback', () {
      expect(searchTextContains('a b c', 'a c'), isFalse);
      expect(searchTextContains('Wi-Fi', 'i f'), isFalse);
    });

    test('an empty query matches nothing', () {
      expect(searchTextContains('anything', ''), isFalse);
    });
  });

  test('foldForSearch drops spaces, hyphens, underscores and dots', () {
    expect(foldForSearch('Wi-Fi 6E_x.y'), 'wifi6exy');
  });
}
