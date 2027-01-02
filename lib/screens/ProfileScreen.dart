import '../utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/ProfileController.dart';
import '../controllers/MainController.dart';
import '../routes/app_routes.dart';
import '../services/inbox_service.dart';
import '../widgets/customer_avatar.dart';
import 'FavouritesScreen.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9F9F9),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text('Profile',
            style: TextStyle(
                color: _dark, fontSize: 18.sp, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: EdgeInsets.all(16.r),
        children: [
          Obx(() {
            final user = controller.user.value;
            final signedIn = controller.isLoggedIn.value;
            return InkWell(
              borderRadius: BorderRadius.circular(16.r),
              onTap: signedIn ? controller.editProfile : controller.signIn,
              child: Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: [
                    CustomerAvatar(url: user?.avatarUrl, size: 56.w),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: signedIn
                            ? [
                                Text(user?.displayName ?? 'Your account',
                                    style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w700,
                                        color: _dark)),
                                if ((user?.phone ?? '').isNotEmpty) ...[
                                  SizedBox(height: 3.h),
                                  Text(user!.phone,
                                      style: TextStyle(
                                          fontSize: 12.sp, color: _grey)),
                                ],
                                if ((user?.email ?? '').isNotEmpty)
                                  Text(user!.email,
                                      style: TextStyle(
                                          fontSize: 12.sp, color: _grey)),
                              ]
                            : [
                                Text('Sign in or create an account',
                                    style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w700,
                                        color: _dark)),
                                SizedBox(height: 3.h),
                                Text('To order, track orders and save addresses.',
                                    style: TextStyle(
                                        fontSize: 12.sp, color: _grey)),
                              ],
                      ),
                    ),
                    Icon(
                        signedIn
                            ? Icons.edit_outlined
                            : Icons.chevron_right_rounded,
                        color: _grey,
                        size: signedIn ? 18.sp : null),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: 20.h),
          _menuGroup([
            _MenuTile(
              icon: Icons.receipt_long_outlined,
              label: 'My orders',
              onTap: () => MainController.openTab(MainController.orders),
            ),
            _MenuTile(
              icon: Icons.location_on_outlined,
              label: 'Saved addresses',
              onTap: () => Get.toNamed(AppRoutes.addresses),
            ),
            _MenuTile(
              icon: Icons.favorite_border_rounded,
              label: 'Favourites',
              onTap: () => Get.to(() => const FavouritesScreen()),
            ),
            _MenuTile(
              icon: Icons.notifications_outlined,
              label: 'Notifications',
              badge: InboxService.to.unread,
              onTap: () => Get.toNamed(AppRoutes.notifications),
            ),
          ]),
          SizedBox(height: 14.h),
          _menuGroup([
            _MenuTile(
              icon: Icons.payments_outlined,
              label: 'Payment methods',
              onTap: () => Get.snackbar(
                  'Coming soon', 'Payment methods are on the way.',
                  snackPosition: SnackPosition.BOTTOM),
            ),
            _MenuTile(
              icon: Icons.help_outline_rounded,
              label: 'Help & support',
              onTap: () => Get.snackbar(
                  'Coming soon', 'Help center is on the way.',
                  snackPosition: SnackPosition.BOTTOM),
            ),
          ]),
          Obx(() => controller.isLoggedIn.value
              ? Padding(
                  padding: EdgeInsets.only(top: 14.h),
                  child: _menuGroup([
                    _MenuTile(
                      icon: Icons.settings_outlined,
                      label: 'Account settings',
                      onTap: () => Get.toNamed(AppRoutes.accountSettings),
                    ),
                    _MenuTile(
                      icon: Icons.logout_rounded,
                      label: 'Log out',
                      danger: true,
                      onTap: controller.logout,
                    ),
                  ]),
                )
              : const SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget _menuGroup(List<_MenuTile> tiles) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: List.generate(tiles.length, (i) {
          return Column(
            children: [
              tiles[i],
              if (i < tiles.length - 1)
                Divider(height: 1, indent: 52.w, color: Colors.grey.shade100),
            ],
          );
        }),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final RxInt? badge;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.badge,
  });

  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    final color = danger ? Colors.red.shade400 : _dark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Row(
          children: [
            Icon(icon, size: 20.sp, color: color),
            SizedBox(width: 16.w),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: color)),
            ),
            if (badge != null)
              Obx(() => badge!.value == 0
                  ? const SizedBox.shrink()
                  : Badge(
                      label: Text('${badge!.value}'),
                      backgroundColor: AppColors.primary)),
            if (!danger)
              Icon(Icons.chevron_right_rounded, color: _grey, size: 20.sp),
          ],
        ),
      ),
    );
  }
}
