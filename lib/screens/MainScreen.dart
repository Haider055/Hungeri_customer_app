import '../utils/app_colors.dart';
import '../utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/CartController.dart';
import '../controllers/MainController.dart';
import '../services/inbox_service.dart';
import 'HomeScreen.dart';
import 'CartScreen.dart';
import 'OrdersScreen.dart';
import 'ProfileScreen.dart';
import 'SearchScreen.dart';

/// The app's home: five tabs under a floating, pill-shaped nav bar.
/// Home scrolls behind the bar; the other tabs end just above it.
class MainScreen extends GetView<MainController> {
  const MainScreen({super.key});

  static const Color _cartBg = Color(0xFFF7F7F8);
  static const Color _accountBg = Color(0xFFF9F9F9);

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();

    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      body: Obx(() => IndexedStack(
            index: controller.tabIndex.value,
            children: const [
              HomeScreen(),
              _AboveNavBar(color: Colors.white, child: SearchScreen()),
              _AboveNavBar(color: _cartBg, child: CartScreen(asTab: true)),
              _AboveNavBar(color: Colors.white, child: OrdersScreen()),
              _AboveNavBar(color: _accountBg, child: ProfileScreen()),
            ],
          )),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: 6.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Mini cart bar — above the nav while the cart has items,
            // except on the Cart tab itself ──
            Obx(() {
              final show = !cart.isEmpty &&
                  controller.tabIndex.value != MainController.cart;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (child, animation) {
                  final curved = CurvedAnimation(
                      parent: animation, curve: Curves.easeOutBack);
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).animate(curved),
                    child: FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                  );
                },
                child: !show
                    ? const SizedBox.shrink(key: ValueKey('cart-bar-empty'))
                    : const _MiniCartBar(key: ValueKey('cart-bar-filled')),
              );
            }),
            const _FloatingNavBar(),
          ],
        ),
      ),
    );
  }
}

/// Keeps a tab's content clear of the floating nav bar, filling the space
/// under it with the tab's background colour.
class _AboveNavBar extends StatelessWidget {
  final Color color;
  final Widget child;
  const _AboveNavBar({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return ColoredBox(
      color: color,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: child,
        ),
      ),
    );
  }
}

// ── Floating nav bar ─────────────────────────────────────────────────────────
class _FloatingNavBar extends GetView<MainController> {
  const _FloatingNavBar();

  static const Color _active = AppColors.primary;
  static const Color _inactive = Color(0xFF929296);

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return Container(
      height: 54.h,
      margin: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 0),
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(27.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Obx(() {
        final current = controller.tabIndex.value;
        final count = cart.itemCount;
        Widget item(int i, IconData on, IconData off, String label,
                {int badge = 0}) =>
            _NavItem(
              selected: current == i,
              icon: current == i ? on : off,
              label: label,
              badge: badge,
              onTap: () => controller.changeTab(i),
            );
        return Row(
          children: [
            item(MainController.home, Icons.restaurant,
                Icons.restaurant_outlined, 'Home'),
            item(MainController.search, Icons.search_rounded,
                Icons.search_rounded, 'Search'),
            item(MainController.cart, Icons.shopping_bag,
                Icons.shopping_bag_outlined, 'Cart',
                badge: count),
            item(MainController.orders, Icons.receipt_long,
                Icons.receipt_long_outlined, 'Orders'),
            item(MainController.account, Icons.person,
                Icons.person_outline_rounded, 'Account',
                badge: InboxService.to.unread.value),
          ],
        );
      }),
    );
  }
}

class _NavItem extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String label;
  final int badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? _FloatingNavBar._active : _FloatingNavBar._inactive;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 21.sp, color: color),
                  if (badge > 0)
                    Positioned(
                      top: -3.h,
                      right: -8.w,
                      child: Container(
                        constraints:
                            BoxConstraints(minWidth: 15.w, minHeight: 15.w),
                        padding: EdgeInsets.symmetric(horizontal: 3.w),
                        decoration: BoxDecoration(
                          color: _FloatingNavBar._active,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.5.sp,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 2.h),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Mini cart bar content — gently pulses the whole time it's visible,
// to keep drawing the eye back to it instead of only animating on entry.
class _MiniCartBar extends StatefulWidget {
  const _MiniCartBar({super.key});

  @override
  State<_MiniCartBar> createState() => _MiniCartBarState();
}

class _MiniCartBarState extends State<_MiniCartBar>
    with SingleTickerProviderStateMixin {
  static const Color _orange = AppColors.primary;
  late final AnimationController _pulseController;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return GestureDetector(
      onTap: () => MainController.openTab(MainController.cart),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) =>
            Transform.scale(scale: _pulse.value, child: child),
        child: Obx(() => Container(
              height: 48.h,
              margin: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 0),
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              decoration: BoxDecoration(
                color: _orange,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                      '${cart.itemCount} item${cart.itemCount > 1 ? 's' : ''} · Rs ${fmtMoneyOr(cart.subtotal)}',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700)),
                  Row(children: [
                    Text('View cart',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700)),
                    Icon(Icons.arrow_forward_ios_rounded,
                        color: Colors.white, size: 12.sp),
                  ]),
                ],
              ),
            )),
      ),
    );
  }
}
