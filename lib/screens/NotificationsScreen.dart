import '../utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/NotificationsController.dart';

class NotificationsScreen extends GetView<NotificationsController> {
  const NotificationsScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  IconData _iconFor(String type) {
    switch (type) {
      case 'order_placed':
        return Icons.receipt_long_rounded;
      case 'order_delivered':
        return Icons.check_circle_rounded;
      case 'order_cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'order_delivered':
        return const Color(0xFF34C759);
      case 'order_cancelled':
        return Colors.red.shade400;
      default:
        return _orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _dark, size: 20.sp),
          onPressed: Get.back,
        ),
        title: Text('Notifications',
            style: TextStyle(
                color: _dark, fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_off_outlined,
                    size: 56.sp, color: Colors.grey.shade300),
                SizedBox(height: 14.h),
                Text('No notifications yet',
                    style: TextStyle(
                        fontSize: 15.sp, fontWeight: FontWeight.w700, color: _dark)),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: EdgeInsets.all(16.r),
          itemCount: controller.notifications.length,
          separatorBuilder: (_, __) => SizedBox(height: 10.h),
          itemBuilder: (context, i) {
            final n = controller.notifications[i];
            final isRead = n['is_read'] == true;
            final type = n['type']?.toString() ?? '';
            final createdAt =
                DateTime.tryParse(n['created_at']?.toString() ?? '') ?? DateTime.now();

            return InkWell(
              onTap: () => controller.markRead(i),
              borderRadius: BorderRadius.circular(14.r),
              child: Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: isRead ? Colors.white : _orange.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: Colors.grey.shade100),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40.w,
                      height: 40.h,
                      decoration: BoxDecoration(
                        color: _colorFor(type).withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_iconFor(type), color: _colorFor(type), size: 20),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n['title'] ?? '',
                              style: TextStyle(
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: _dark)),
                          SizedBox(height: 4.h),
                          Text(n['body'] ?? '',
                              style: TextStyle(fontSize: 12.sp, color: _grey, height: 1.4)),
                          SizedBox(height: 6.h),
                          Text(DateFormat('MMM d, h:mm a').format(createdAt),
                              style: TextStyle(fontSize: 10.5.sp, color: _grey)),
                        ],
                      ),
                    ),
                    if (!isRead)
                      Container(
                        width: 8.w,
                        height: 8.h,
                        margin: EdgeInsets.only(top: 4.h),
                        decoration:
                            const BoxDecoration(color: _orange, shape: BoxShape.circle),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
