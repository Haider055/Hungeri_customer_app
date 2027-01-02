import '../utils/app_colors.dart';
import '../utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../controllers/OrderDetailController.dart';
import '../models/OrderModel.dart';
import '../models/OrderTotals.dart';
import 'RestaurantReviewsScreen.dart' show ReviewBody;

class OrderDetailScreen extends GetView<OrderDetailController> {
  const OrderDetailScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  static const List<_Step> _steps = [
    _Step('Order placed', Icons.receipt_long_rounded),
    _Step('Accepted', Icons.storefront_rounded),
    _Step('Preparing', Icons.soup_kitchen_rounded),
    _Step('Ready', Icons.shopping_bag_rounded),
    _Step('On the way', Icons.delivery_dining_rounded),
    _Step('Delivered', Icons.home_rounded),
  ];
  static final List<_Step> _pickupSteps = [
    ..._steps.take(4),
    const _Step('Collected', Icons.home_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _dark, size: 20.sp),
          onPressed: Get.back,
        ),
        title: Text('Order details',
            style: TextStyle(
                color: _dark, fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final order = controller.order.value;
        if (order == null) {
          return Center(
              child: Text(controller.error.value,
                  style: const TextStyle(color: _grey)));
        }

        return RefreshIndicator(
          color: _orange,
          onRefresh: controller.refreshOrder,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(16.r),
            children: [
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('#${order.orderNumber}',
                            style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                color: _dark)),
                        Text(
                            DateFormat('MMM d, y · h:mm a')
                                .format(order.createdAt),
                            style: TextStyle(fontSize: 11.sp, color: _grey)),
                      ],
                    ),
                    if (order.isActive && _arrival(order) != null) ...[
                      SizedBox(height: 6.h),
                      Text(_arrival(order)!,
                          style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: _dark)),
                    ],
                    SizedBox(height: 16.h),
                    if (order.isCancelled) ...[
                      _cancelledBanner(order),
                      if (order.timeline.isNotEmpty) SizedBox(height: 16.h),
                    ],
                    // The server's timeline, as it comes: done/current are
                    // worked out and a cancelled order's is shorter. The local
                    // six steps are only a fallback for older responses.
                    if (order.timeline.isNotEmpty)
                      _serverTimeline(order.timeline)
                    else if (!order.isCancelled)
                      _statusTimeline(order),
                    if (order.canCancel) ...[
                      SizedBox(height: 12.h),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: controller.isCancelling.value
                              ? null
                              : controller.cancelOrder,
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade200)),
                          child: Text(controller.isCancelling.value
                              ? 'Cancelling…'
                              : 'Cancel order'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!order.isActive) ...[
                SizedBox(height: 14.h),
                SizedBox(
                  width: double.infinity,
                  child: Obx(() => OutlinedButton.icon(
                        onPressed: controller.isReordering.value
                            ? null
                            : controller.orderAgain,
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Order again'),
                      )),
                ),
              ],
              if (order.canReview || order.review != null) ...[
                SizedBox(height: 14.h),
                _reviewCard(order),
              ],
              if (order.rider != null) ...[
                SizedBox(height: 14.h),
                _riderCard(order.rider!),
              ],
              SizedBox(height: 14.h),
              _sectionCard(
                title: order.restaurantName,
                icon: Icons.storefront_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...order.items.map((i) => Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${i.quantity}x ${i.name}',
                                        style: TextStyle(
                                            fontSize: 13.sp, color: _dark)),
                                    if (i.variant != null ||
                                        i.options.isNotEmpty)
                                      Text(
                                          [
                                            if (i.variant != null) i.variant!,
                                            ...i.options
                                          ].join(', '),
                                          style: TextStyle(
                                              fontSize: 11.sp, color: _grey)),
                                  ],
                                ),
                              ),
                              Text('Rs ${fmtMoney(i.lineTotalValue)}',
                                  style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: _dark)),
                            ],
                          ),
                        )),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      child: Divider(height: 1, color: Colors.grey.shade100),
                    ),
                    for (final (i, line) in order.totals.lines.indexed) ...[
                      if (i > 0) SizedBox(height: 6.h),
                      _billRow(line.label, line.amount),
                    ],
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      child: Divider(height: 1, color: Colors.grey.shade100),
                    ),
                    _billRow('Total', order.totalValue, bold: true),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              if (!order.isPickup) _sectionCard(
                title: 'Delivery address',
                icon: Icons.location_on_outlined,
                child: Text(
                    [order.deliveryAddress, order.deliveryCity]
                        .where((p) => p.isNotEmpty)
                        .join(', '),
                    style:
                        TextStyle(fontSize: 13.sp, color: _dark, height: 1.4)),
              ),
              if (order.specialInstructions != null &&
                  order.specialInstructions!.isNotEmpty) ...[
                SizedBox(height: 14.h),
                _sectionCard(
                  title: 'Special instructions',
                  icon: Icons.edit_note_rounded,
                  child: Text(order.specialInstructions!,
                      style: TextStyle(fontSize: 13.sp, color: _dark)),
                ),
              ],
              SizedBox(height: 14.h),
              _sectionCard(
                title: 'Payment',
                icon: Icons.payments_outlined,
                child: Text(
                    const ['cod', 'cash'].contains(order.paymentMethod)
                        ? (order.isPickup
                            ? 'Cash at the restaurant'
                            : 'Cash on delivery')
                        : order.paymentMethod,
                    style: TextStyle(fontSize: 13.sp, color: _dark)),
              ),
              // Also for reading the answer to an earlier report.
              if (order.canReportIssue || !order.isActive) ...[
                SizedBox(height: 6.h),
                TextButton.icon(
                  onPressed: controller.openIssues,
                  icon: const Icon(Icons.help_outline_rounded),
                  label: Text(order.canReportIssue
                      ? 'Report a problem'
                      : 'Your problem reports'),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }

  Widget _reviewCard(OrderModel order) {
    final review = order.review;
    return _sectionCard(
      title: review == null ? 'How was it?' : 'Your review',
      icon: Icons.star_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (review != null) ReviewBody(review),
          // The restaurant's answer makes a review final.
          if (review == null || review.reply == null)
            TextButton(
              onPressed: controller.rate,
              child: Text(review == null ? 'Rate your order' : 'Edit review'),
            ),
        ],
      ),
    );
  }

  /// "Arriving around 8:15 PM", or the chosen time for an order ahead.
  static String? _arrival(OrderModel order) {
    final at = order.scheduledFor ?? order.promisedAt;
    if (at == null) return null;
    final now = DateTime.now();
    final today =
        at.year == now.year && at.month == now.month && at.day == now.day;
    final time = DateFormat(today ? 'h:mm a' : 'EEE d MMM, h:mm a').format(at);
    if (order.scheduledFor != null) return 'Scheduled for $time';
    return order.isPickup ? 'Ready around $time' : 'Arriving around $time';
  }

  static IconData _iconFor(String key) {
    switch (key) {
      case 'placed':
        return Icons.receipt_long_rounded;
      case 'accepted':
        return Icons.storefront_rounded;
      case 'preparing':
        return Icons.soup_kitchen_rounded;
      case 'ready':
        return Icons.shopping_bag_rounded;
      case 'picked_up':
        return Icons.delivery_dining_rounded;
      case 'delivered':
        return Icons.home_rounded;
      case 'cancelled':
      case 'canceled':
      case 'rejected':
        return Icons.close_rounded;
      default:
        return Icons.circle;
    }
  }

  Widget _serverTimeline(List<OrderTimelineStep> steps) {
    return Column(
      children: List.generate(steps.length, (i) {
        final step = steps[i];
        final isLast = i == steps.length - 1;
        final failed =
            const ['cancelled', 'canceled', 'rejected'].contains(step.key);
        final accent = failed ? Colors.red : _orange;
        final lit = step.done || step.current;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 28.w,
                    height: 28.h,
                    decoration: BoxDecoration(
                      color: lit ? accent : Colors.grey.shade200,
                      shape: BoxShape.circle,
                      border: step.current && !failed
                          ? Border.all(
                              color: accent.withValues(alpha: 0.3), width: 3)
                          : null,
                    ),
                    child: Icon(_iconFor(step.key),
                        size: 15.sp,
                        color: lit ? Colors.white : Colors.grey.shade400),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: step.done && steps[i + 1].done ||
                                steps[i + 1].current
                            ? _orange
                            : Colors.grey.shade200,
                      ),
                    ),
                ],
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 20.h, top: 4.h),
                  child: Text(step.label,
                      style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: step.current
                              ? FontWeight.w800
                              : lit
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                          color: failed
                              ? Colors.red.shade700
                              : lit
                                  ? _dark
                                  : Colors.grey.shade400)),
                ),
              ),
              if (step.at != null && lit)
                Padding(
                  padding: EdgeInsets.only(top: 6.h, left: 8.w),
                  child: Text(DateFormat('h:mm a').format(step.at!),
                      style: TextStyle(fontSize: 11.sp, color: _grey)),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _riderCard(OrderRider rider) {
    return _sectionCard(
      title: 'Your rider',
      icon: Icons.delivery_dining_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20.r,
                backgroundColor: _orange.withValues(alpha: 0.12),
                child: Icon(Icons.person_rounded, color: _orange, size: 22.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(rider.name,
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: _dark)),
              ),
              if (rider.phone != null)
                IconButton.filled(
                  onPressed: controller.callRider,
                  style: IconButton.styleFrom(backgroundColor: _orange),
                  icon: Icon(Icons.call_rounded,
                      color: Colors.white, size: 18.sp),
                  tooltip: 'Call ${rider.name}',
                ),
            ],
          ),
          if (rider.hasLocation) ...[
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: SizedBox(
                height: 170.h,
                // Rebuilt when the rider moves.
                child: GoogleMap(
                  key: ValueKey('${rider.latitude},${rider.longitude}'),
                  liteModeEnabled: true,
                  initialCameraPosition: CameraPosition(
                    target: LatLng(rider.latitude!, rider.longitude!),
                    zoom: 15,
                  ),
                  markers: {
                    Marker(
                      markerId: const MarkerId('rider'),
                      position: LatLng(rider.latitude!, rider.longitude!),
                      infoWindow: InfoWindow(title: rider.name),
                    ),
                  },
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  mapToolbarEnabled: false,
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Text(rider.progressText,
                style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                    color: _dark)),
            if (rider.locationAt != null) ...[
              SizedBox(height: 4.h),
              Text(
                  'Location updated ${DateFormat('h:mm a').format(rider.locationAt!)}',
                  style: TextStyle(fontSize: 11.sp, color: _grey)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _cancelledBanner(OrderModel order) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        children: [
          const Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.endedTitle,
                    style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.red.shade700)),
                if (order.endedDetail != null) ...[
                  SizedBox(height: 2.h),
                  Text(order.endedDetail!,
                      style: TextStyle(
                          fontSize: 12.5.sp, color: Colors.red.shade700)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusTimeline(OrderModel order) {
    final currentStep = order.statusStep;
    // Collecting it is the last step of a pickup order.
    final steps = order.isPickup ? _pickupSteps : _steps;
    return Column(
      children: List.generate(steps.length, (i) {
        final done = i <= currentStep;
        final isLast = i == steps.length - 1;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 28.w,
                    height: 28.h,
                    decoration: BoxDecoration(
                      color: done ? _orange : Colors.grey.shade200,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(steps[i].icon,
                        size: 15.sp,
                        color: done ? Colors.white : Colors.grey.shade400),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: i < currentStep ? _orange : Colors.grey.shade200,
                      ),
                    ),
                ],
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 20.h, top: 4.h),
                  child: Text(steps[i].label,
                      style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                          color: done ? _dark : Colors.grey.shade400)),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _billRow(String label, double amount, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: bold ? 15.sp : 13.sp,
                color: bold ? _dark : _grey,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        Text(fmtBillAmount(amount),
            style: TextStyle(
                fontSize: bold ? 15.sp : 13.sp,
                color: _dark,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
      ],
    );
  }

  Widget _sectionCard(
      {required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 17.sp, color: _orange),
            SizedBox(width: 8.w),
            Text(title,
                style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: _dark)),
          ]),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}

class _Step {
  final String label;
  final IconData icon;
  const _Step(this.label, this.icon);
}
