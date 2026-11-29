class AppConstants {
  AppConstants._();

  // Every customer-app route lives under the /customer prefix (Hungeri API v1,
  // 14 Nov 2026). It's a base-path change only — endpoint paths below stay as
  // '/auth/...', '/restaurants', '/orders', etc. and pick the prefix up here.
  static const String apiRoot =
      'https://chocolate-pheasant-698535.hostingersite.com/api/v1';
  static const String baseUrl = '$apiRoot/customer';

  // ── Realtime (Pusher Channels) ────────────────────────────
  // Private channels (private-orders.{order_id}) are signed by the API at
  // POST /api/v1/broadcasting/auth with the customer's bearer token.
  static const String pusherKey = '24f8be8a0ba8998cb3d1';
  static const String pusherCluster = 'ap2';
  static const String broadcastingAuthUrl = '$apiRoot/broadcasting/auth';

  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';

  /// This phone's sign-in id (64 hex chars), kept in secure storage. Never
  /// cleared on sign-out — only an app reinstall loses it.
  static const String deviceIdKey = 'device_id';

  /// Tokens from the old dummy sign-in started with this. They mean nothing
  /// to the server, so ApiService never sends them and SessionService drops
  /// them on launch.
  static const String mockTokenPrefix = 'mock_token';

  static const double deliveryFeeDefault = 180.0;

  // Same key already embedded for the Maps SDK in AndroidManifest.xml /
  // AppDelegate.swift — reused here for the Places Autocomplete + Details
  // HTTP APIs (Places API must be enabled on that project).
  static const String googleMapsApiKey =
      'AIzaSyC-UaGizRbz4XQ70vLX1N1ouymoblTQ6y0';
}
