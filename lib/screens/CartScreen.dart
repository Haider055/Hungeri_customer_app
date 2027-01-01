import '../utils/app_colors.dart';
import '../widgets/quote_notice.dart';
import '../utils/format.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/CartController.dart';
import '../controllers/MainController.dart';
import '../models/CartModel.dart';
import '../models/RestaurantModel.dart';
import '../routes/app_routes.dart';
import '../services/active_orders_service.dart';
import '../services/session_service.dart';

class CartScreen extends GetView<CartController> {
  const CartScreen({super.key, this.asTab = false});

  /// Shown as the Cart tab of the main screen: no back button, and
  /// "add more" / "browse" open screens instead of going back.
  final bool asTab;

  void _addMore() {
    if (!asTab) return Get.back();
    final r = controller.restaurant.value;
    if (r == null) return MainController.openTab(MainController.home);
    Get.toNamed(AppRoutes.restaurant, arguments: r);
  }

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);
  static const Color _bg = Color(0xFFF7F7F8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: asTab
            ? null
            : Padding(
                padding: EdgeInsets.only(left: 16.w),
                child: GestureDetector(
                  onTap: Get.back,
                  child: Container(
                    width: 38.w,
                    height: 38.h,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Icon(Icons.arrow_back_rounded,
                        color: _dark, size: 19.sp),
                  ),
                ),
              ),
        leadingWidth: asTab ? null : 60.w,
        centerTitle: true,
        title: Text('My Cart',
            style: TextStyle(
                color: _dark, fontSize: 17.sp, fontWeight: FontWeight.w800)),
      ),
      body: Obx(() {
        if (controller.isEmpty) {
          return _EmptyCart(
            onBrowse: asTab
                ? () => MainController.openTab(MainController.home)
                : Get.back,
          );
        }

        final r = controller.restaurant.value;

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
                children: [
                  if (r != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: 14.h),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: _orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.storefront_rounded,
                              color: _orange, size: 15.sp),
                          SizedBox(width: 6.w),
                          Text(r.name,
                              style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                  color: _dark)),
                        ]),
                      ),
                    ),
                  ...controller.items
                      .map((c) => _CartItemTile(item: c, restaurant: r)),
                  SizedBox(height: 4.h),
                  _AddMoreItemsButton(onTap: _addMore),
                  SizedBox(height: 22.h),
                  _billSummary(),
                  if (!ActiveOrdersService.to.canPlaceOrder) ...[
                    SizedBox(height: 14.h),
                    const OrderLimitNotice(),
                  ],
                ],
              ),
            ),
            _checkoutBar(),
          ],
        );
      }),
    );
  }

  Widget _billSummary() {
    return Container(
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: EdgeInsets.all(6.r),
              decoration: BoxDecoration(
                color: _orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child:
                  Icon(Icons.receipt_long_rounded, color: _orange, size: 16.sp),
            ),
            SizedBox(width: 8.w),
            Text('Order Summary',
                style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    color: _dark)),
          ]),
          SizedBox(height: 16.h),
          // The quote's rows, shown as-is (POST /orders/quote) — no app maths.
          if (controller.totals == null)
            Text(
                controller.quoteError.value.isNotEmpty
                    ? 'Price unavailable right now.'
                    : 'Calculating price…',
                style: TextStyle(fontSize: 13.sp, color: _grey))
          else
            for (final (i, line) in controller.totals!.lines.indexed) ...[
              if (i > 0) SizedBox(height: 10.h),
              _billRow(line.label, line.amount),
            ],
          Padding(
            padding: EdgeInsets.symmetric(vertical: 14.h),
            child: DottedDivider(color: Colors.grey.shade300),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F8),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: _billRow('Total Amount', controller.total, bold: true),
          ),
          const QuoteNotice(padding: EdgeInsets.only(top: 12)),
        ],
      ),
    );
  }

  // No Obx here — `amount` is a plain double resolved by the caller, and
  // this whole widget already rebuilds inside the parent Obx in build().
  Widget _billRow(String label, double? amount, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: bold ? 16.sp : 13.sp,
                color: bold ? _dark : _grey,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                  text: (amount ?? 0) < 0 ? '−Rs ' : 'Rs ',
                  style: TextStyle(
                      color: _dark,
                      fontSize: bold ? 13.sp : 11.sp,
                      fontWeight: FontWeight.w700)),
              TextSpan(
                  text: fmtMoneyOr(amount?.abs()),
                  style: TextStyle(
                      color: _dark,
                      fontSize: bold ? 17.sp : 13.sp,
                      fontWeight: bold ? FontWeight.w800 : FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }

  /// Browsing and the cart are open to guests; checkout needs an account,
  /// and a third order in progress is stopped here.
  Future<void> _proceedToCheckout() async {
    if (!await SessionService.to.ensureSignedIn()) return;
    if (!await ActiveOrdersService.to.ensureCanPlace()) {
      await showOrderLimitDialog();
      return;
    }
    Get.toNamed(AppRoutes.checkout);
  }

  Widget _checkoutBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, -4)),
          ],
        ),
        child: Container(
          width: double.infinity,
          height: 56.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28.r),
            boxShadow: [
              BoxShadow(
                  color: _dark.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6)),
            ],
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _dark,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28.r)),
            ),
            onPressed: _proceedToCheckout,
            child: Obx(() => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Proceed Transactions · Rs ${fmtMoneyOr(controller.total)}',
                      style: TextStyle(
                          fontSize: 15.sp, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(width: 8.w),
                    Icon(Icons.arrow_forward_rounded, size: 18.sp),
                  ],
                )),
          ),
        ),
      ),
    );
  }
}

// ── Dashed/dotted horizontal divider ────────────────────────────
class DottedDivider extends StatelessWidget {
  final Color color;
  const DottedDivider({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 5.0;
        const gap = 4.0;
        final dashCount = (constraints.maxWidth / (dashWidth + gap)).floor();
        return Row(
          children: List.generate(
            dashCount,
            (_) => Padding(
              padding: const EdgeInsets.only(right: gap),
              child: Container(width: dashWidth, height: 1, color: color),
            ),
          ),
        );
      },
    );
  }
}

// ── "Add more items" affordance ─────────────────────────────────
class _AddMoreItemsButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddMoreItemsButton({required this.onTap});

  static const Color _orange = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: _orange.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline_rounded, color: _orange, size: 18.sp),
            SizedBox(width: 6.w),
            Text('Add more items',
                style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: _orange)),
          ],
        ),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItem item;
  final RestaurantModel? restaurant;
  const _CartItemTile({required this.item, this.restaurant});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CartController>();
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: CachedNetworkImage(
              imageUrl: item.item.imageUrl ??
                  'https://picsum.photos/seed/menu${item.item.id}/200/200',
              width: 76.w,
              height: 76.h,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                  width: 76.w, height: 76.h, color: Colors.grey.shade100),
              errorWidget: (_, __, ___) => Container(
                width: 76.w,
                height: 76.h,
                color: Colors.grey.shade100,
                child:
                    Icon(Icons.restaurant_rounded, color: _grey, size: 24.sp),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: _dark)),
                if (item.optionsSummary.isNotEmpty) ...[
                  SizedBox(height: 3.h),
                  Text(item.optionsSummary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.sp, color: _grey)),
                ],
                if (item.note != null && item.note!.isNotEmpty) ...[
                  SizedBox(height: 3.h),
                  Text('Note: ${item.note}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11.sp,
                          color: _grey,
                          fontStyle: FontStyle.italic)),
                ],
                if (restaurant != null) ...[
                  SizedBox(height: 6.h),
                  Row(children: [
                    Icon(Icons.access_time_filled_rounded,
                        size: 12.sp, color: _grey),
                    SizedBox(width: 4.w),
                    Text(
                        '${restaurant!.estimatedPrepTime}-'
                        '${restaurant!.estimatedPrepTime + 5} min',
                        style: TextStyle(fontSize: 11.sp, color: _grey)),
                    SizedBox(width: 10.w),
                    Icon(Icons.star_rounded, size: 14.sp, color: _orange),
                    SizedBox(width: 2.w),
                    Text(restaurant!.displayRating,
                        style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: _dark)),
                  ]),
                ],
                SizedBox(height: 10.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: 'Rs ',
                            style: TextStyle(
                                color: _dark,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700)),
                        TextSpan(
                            text: fmtMoneyOr(controller.lineTotalFor(item)),
                            style: TextStyle(
                                color: _dark,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    _stepper(controller),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepper(CartController controller) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepBtn(Icons.remove_rounded, () => controller.decrement(item)),
          SizedBox(
            width: 22.w,
            child: Text('${item.quantity}'.padLeft(2, '0'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: _dark)),
          ),
          Padding(
            padding: EdgeInsets.all(3.r),
            child: GestureDetector(
              onTap: () => controller.increment(item),
              child: Container(
                width: 24.w,
                height: 24.h,
                decoration:
                    const BoxDecoration(color: _dark, shape: BoxShape.circle),
                child:
                    Icon(Icons.add_rounded, size: 15.sp, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        child: Icon(icon, size: 15.sp, color: _dark),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  final VoidCallback onBrowse;
  const _EmptyCart({required this.onBrowse});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110.w,
              height: 110.h,
              decoration: BoxDecoration(
                color: _orange.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.shopping_bag_outlined,
                  size: 48.sp, color: _orange.withValues(alpha: 0.6)),
            ),
            SizedBox(height: 20.h),
            Text('Your cart is empty',
                style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: _dark)),
            SizedBox(height: 6.h),
            Text('Add items from a restaurant to get started',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.sp, color: _grey)),
            SizedBox(height: 20.h),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
              onPressed: onBrowse,
              child: const Text('Browse restaurants'),
            ),
          ],
        ),
      ),
    );
  }
}
