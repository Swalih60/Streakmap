/// App-wide configuration. Fill in the RevenueCat public SDK keys before
/// release (RevenueCat dashboard → Project → API keys). Public keys are safe
/// to ship inside the app.
class AppConfig {
  static const appName = 'Streakmap';

  /// RevenueCat public API keys. While these still start with "REPLACE",
  /// the store is treated as "not configured" and the paywall says so.
  static const revenueCatAppleKey = 'REPLACE_WITH_appl_KEY';
  static const revenueCatGoogleKey = 'REPLACE_WITH_goog_KEY';

  /// RevenueCat entitlement that unlocks Pro.
  static const entitlementId = 'pro';

  /// Free plan limit on active (non-archived) habits.
  static const freeHabitLimit = 3;

  /// Number of habit colours available on the free plan.
  static const freeColorCount = 6;

  // Hosted on GitHub Pages from the docs/ folder. Update after publishing.
  static const privacyUrl = 'https://swalih60.github.io/Habitgrid/privacy.html';
  static const termsUrl = 'https://swalih60.github.io/Habitgrid/terms.html';
  static const appleEulaUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const supportEmail = 'support@EXAMPLE.com';

  static bool get storeConfigured =>
      !revenueCatAppleKey.startsWith('REPLACE') ||
      !revenueCatGoogleKey.startsWith('REPLACE');
}
