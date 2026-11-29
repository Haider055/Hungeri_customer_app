import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  final _connectivity = Connectivity();

  final RxBool isOnline = true.obs; // default true — don't block on start

  void init() {
    // Listen for changes
    _connectivity.onConnectivityChanged.listen((results) {
      isOnline.value = results.any((r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet);
    });
    // Check current status without awaiting — don't block startup
    _checkNow();
  }

  Future<void> _checkNow() async {
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = results.any((r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet);
    } catch (_) {
      // If check fails, assume online so mock data can load
      isOnline.value = true;
    }
  }

  Future<bool> checkConnection() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet);
    } catch (_) {
      return true;
    }
  }
}
