import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/home/home_carousel.dart';

void main() {
  test('carousel item widths follow the design at 384 dp: 193, 99 and 44', () {
    final widths = HomeCarousel.itemWidths(384);
    expect(widths.large, 193);
    expect(widths.medium, 99);
    expect(widths.small, 44);
  });

  test('the small item stays 44 on a wider phone', () {
    final widths = HomeCarousel.itemWidths(412);
    expect(widths.small, 44);
    // 16 + large + 8 + medium + 8 + small + 16 fills the width.
    expect(16 + widths.large + 8 + widths.medium + 8 + widths.small + 16, 412);
  });
}
