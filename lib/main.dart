import 'package:devstine_customer/bindings/MyBindings.dart';
import 'package:devstine_customer/services/connectivity_service.dart';
import 'package:devstine_customer/routes/app_pages.dart';
import 'package:devstine_customer/routes/app_routes.dart';
import 'package:devstine_customer/utils/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:devstine_customer/services/session_service.dart';
import 'package:devstine_customer/services/fcm_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // debugPrint also writes to the device log in release builds, and the API
  // log lines carry addresses and phone numbers.
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Draw behind the status and navigation bars and make both transparent,
  // so each screen's own background shows through them on every page.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    // No grey scrim behind the 3-button bar.
    systemNavigationBarContrastEnforced: false,
  ));

  // Push listeners first, so a sign-in restored below can register.
  await FcmService.instance.init();

  // Restore the signed-in customer (if any) before the first screen.
  await Get.putAsync<SessionService>(() => SessionService().init(),
      permanent: true);

  ConnectivityService.instance.init();

  runApp(const DevstineCustomerApp());
}

class DevstineCustomerApp extends StatelessWidget {
  const DevstineCustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return GetMaterialApp(
          title: 'Hungeri',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          initialBinding: InitialBinding(),
          initialRoute: AppRoutes.splash,
          getPages: AppPages.pages,
          defaultTransition: Transition.cupertino,

          // Global offline banner
          builder: (context, child) => Column(
            children: [
              Expanded(child: child ?? const SizedBox()),
              Obx(() {
                final online = ConnectivityService.instance.isOnline.value;
                if (online) return const SizedBox.shrink();
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  color: Colors.red.shade700,
                  child: const Text(
                    'No internet connection',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
