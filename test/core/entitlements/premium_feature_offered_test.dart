import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak_calculator_flutter/core/entitlements/premium_feature.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android lists the ad-free perk', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    expect(appShowsAdsOnThisPlatform, isTrue);
    expect(PremiumFeature.offered, PremiumFeature.values);
  });

  // iOS ships without an ad SDK (Guideline 5.6), so "ad-free" would be a
  // misleading Premium perk there.
  test('iOS never lists the ad-free perk', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(appShowsAdsOnThisPlatform, isFalse);
    expect(PremiumFeature.offered, isNot(contains(PremiumFeature.adFree)));
    expect(
      PremiumFeature.offered.length,
      PremiumFeature.values.length - 1,
    );
  });
}
