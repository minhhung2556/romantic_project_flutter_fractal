import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('RomanticColor', () {
    test('rainbowColorList returns the requested number of colors', () {
      expect(RomanticColor.rainbowColorList(30), hasLength(30));
      expect(RomanticColor.rainbowColorList(1), hasLength(1));
      expect(RomanticColor.rainbowColorList(0), isEmpty);
    });

    test('rainbowColorList applies the alpha value', () {
      final opaque = RomanticColor.rainbowColorList(10);
      expect(opaque.every((c) => c.toARGB32() >> 24 == 0xff), isTrue);

      final translucent = RomanticColor.rainbowColorList(10, 0x80);
      expect(translucent.every((c) => c.toARGB32() >> 24 == 0x80), isTrue);

      final faint = RomanticColor.rainbowColorList(10, 5);
      expect(faint.every((c) => c.toARGB32() >> 24 == 5), isTrue);
    });

    test('fromHex parses the supported formats', () {
      expect(RomanticColor.fromHex('aabbcc'), const Color(0xffaabbcc));
      expect(RomanticColor.fromHex('#aabbcc'), const Color(0xffaabbcc));
      expect(RomanticColor.fromHex('80aabbcc'), const Color(0x80aabbcc));
      expect(RomanticColor.fromHex('#80aabbcc'), const Color(0x80aabbcc));
    });

    test('fromHex returns transparent for invalid input', () {
      expect(RomanticColor.fromHex('not a color'), Colors.transparent);
    });

    test('toHex formats as aarrggbb', () {
      const color = Color(0x80aabbcc);
      expect(color.toHex(), '#80aabbcc');
      expect(color.toHex(leadingHashSign: false), '80aabbcc');
      expect(const Color(0xff000000).toHex(), '#ff000000');
    });

    test('toHex and fromHex round trip', () {
      const color = Color(0xcc12ab90);
      expect(RomanticColor.fromHex(color.toHex()), color);
    });

    test('randomColor honours withAlpha', () {
      for (var i = 0; i < 20; i++) {
        expect(RomanticColor.randomColor(false).toARGB32() >> 24, 0xff);
      }
    });
  });
}
