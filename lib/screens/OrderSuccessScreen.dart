import '../utils/app_colors.dart';
import '../utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../models/OrderModel.dart';
import '../routes/app_routes.dart';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    final order = args is Map<String, dynamic>
        ? OrderModel.fromJson(args)
        : args is Map
            ? OrderModel.fromJson(args.cast<String, dynamic>())
            : null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96.w,
                height: 96.h,
                decoration: BoxDecoration(
                  color: const Color(0xFF34C759).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Color(0xFF34C759), size: 52),
              ),
              SizedBox(height: 24.h),
              Text('Order placed!',
                  style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.w800,
                      color: _dark)),
              SizedBox(height: 8.h),
              Text(
                order != null
                    ? 'Your order #${order.orderNumber} has been sent to ${order.restaurantName}.'
                    : 'Your order has been placed successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5.sp, color: _grey, height: 1.5),
              ),
              SizedBox(height: 24.h),
              if (order != null)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Column(
                    children: [
                      _row('Order number', order.orderNumber),
                      SizedBox(height: 10.h),
                      // From the quote's delivery estimate; hidden rather
                      // than guessed when there isn't one.
                      if (order.scheduledFor != null) ...[
                        _row('Ordered for',
                            DateFormat('EEE d MMM, h:mm a')
                                .format(order.scheduledFor!)),
                        SizedBox(height: 10.h),
                      ] else if (!order.isPickup && order.etaText != null) ...[
                        _row('Estimated delivery', order.etaText!),
                        SizedBox(height: 10.h),
                      ],
                      _row('Total amount',
                          'Rs ${fmtMoney(order.totalValue)}'),
                    ],
                  ),
                ),
              SizedBox(height: 32.h),
              SizedBox(
                width: double.infinity,
                height: 52.h,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  onPressed: order != null
                      ? () => Get.offNamed(AppRoutes.orderDetail,
                          arguments: order)
                      : () => Get.offAllNamed(AppRoutes.home),
                  child: Text('Track order',
                      style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700)),
                ),
              ),
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                height: 52.h,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  onPressed: () => Get.offAllNamed(AppRoutes.home),
                  child: Text('Back to home',
                      style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: _dark)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13.sp, color: _grey)),
        Text(value,
            style: TextStyle(
                fontSize: 13.sp, fontWeight: FontWeight.w700, color: _dark)),
      ],
    );
  }
}
