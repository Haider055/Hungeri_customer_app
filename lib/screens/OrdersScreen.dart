import '../utils/app_colors.dart';
import '../utils/format.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/OrdersController.dart';
import '../models/OrderModel.dart';
import '../routes/app_routes.dart';

class OrdersScreen extends GetView<OrdersController> {
  const OrdersScreen({super.key});

  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text('My orders',
            style: TextStyle(
                color: _dark, fontSize: 18.sp, fontWeight: FontWeight.w800)),
      ),
      body: Obx(() {
        if (!controller.session.isLoggedIn.value) {
          return _signInPrompt();
        }
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error.value.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(controller.error.value,
                    style: const TextStyle(color: _grey)),
                SizedBox(height: 12.h),
                ElevatedButton(
                    onPressed: controller.refresh, child: const Text('Retry')),
              ],
            ),
          );
        }
        if (controller.orders.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.r),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 64.sp, color: Colors.grey.shade300),
                  SizedBox(height: 16.h),
                  Text('No orders yet',
                      style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w700,
                          color: _dark)),
                  SizedBox(height: 6.h),
                  Text('Your orders will show up here once you order.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.sp, color: _grey)),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: EdgeInsets.all(16.r),
            children: [
              if (controller.active.isNotEmpty) ...[
                _sectionLabel('Active orders'),
                ...controller.active.map((o) => _OrderCard(order: o)),
                SizedBox(height: 12.h),
              ],
              if (controller.past.isNotEmpty) ...[
                _sectionLabel('Past orders'),
                ...controller.past.map((o) => _OrderCard(order: o)),
              ],
              if (controller.hasMore.value)
                TextButton(
                  onPressed:
                      controller.isLoadingMore.value ? null : controller.loadMore,
                  child: Text(controller.isLoadingMore.value
                      ? 'Loading…'
                      : 'Show older orders'),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _signInPrompt() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 64.sp, color: Colors.grey.shade300),
            SizedBox(height: 16.h),
            Text('Sign in to see your orders',
                style: TextStyle(
                    fontSize: 17.sp, fontWeight: FontWeight.w700, color: _dark)),
            SizedBox(height: 6.h),
            Text('Your orders and their live status show up here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.sp, color: _grey)),
            SizedBox(height: 18.h),
            ElevatedButton(
              onPressed: controller.session.ensureSignedIn,
              child: const Text('Sign in'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h, top: 6.h),
      child: Text(text,
          style: TextStyle(
              fontSize: 13.sp, fontWeight: FontWeight.w700, color: _grey)),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  Color get _statusColor {
    if (order.isCancelled) return Colors.red.shade400;
    if (order.isDelivered) return const Color(0xFF34C759);
    return _orange;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.orderDetail, arguments: order),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: Colors.grey.shade300, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: order.restaurantCover != null
                  ? CachedNetworkImage(
                      imageUrl: order.restaurantCover!,
                      width: 56.w,
                      height: 56.h,
                      fit: BoxFit.cover)
                  : Container(
                      width: 56.w,
                      height: 56.h,
                      color: Colors.grey.shade100,
                      child: Icon(Icons.restaurant,
                          color: Colors.grey.shade300, size: 24.sp),
                    ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(order.restaurantName,
                            style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: _dark),
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text('Rs ${fmtMoney(order.totalValue)}',
                          style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: _dark)),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    order.items
                        .map((i) => '${i.quantity}x ${i.name}')
                        .join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.sp, color: _grey),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      Container(
                        width: 6.w,
                        height: 6.h,
                        decoration: BoxDecoration(
                            color: _statusColor, shape: BoxShape.circle),
                      ),
                      SizedBox(width: 6.w),
                      Text(order.statusLabel,
                          style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              color: _statusColor)),
                      const Spacer(),
                      Text(DateFormat('MMM d, h:mm a').format(order.createdAt),
                          style: TextStyle(fontSize: 11.sp, color: _grey)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
