import '../utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/NotificationsController.dart';
import '../models/NotificationModel.dart';

class NotificationsScreen extends GetView<NotificationsController> {
  const NotificationsScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  static const _bad = {'cancelled', 'declined', 'rejected', 'failed'};

  IconData _iconFor(NotificationModel n) {
    if (n.status == 'delivered') return Icons.check_circle_rounded;
    if (_bad.contains(n.status)) return Icons.cancel_rounded;
    return n.orderId == null
        ? Icons.notifications_rounded
        : Icons.receipt_long_rounded;
  }

  Color _colorFor(NotificationModel n) {
    if (n.status == 'delivered') return const Color(0xFF34C759);
    return _bad.contains(n.status) ? Colors.red.shade400 : _orange;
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
        actions: [
          Obx(() => controller.unread.value == 0
              ? const SizedBox.shrink()
              : TextButton(
                  onPressed: controller.markAllRead,
                  child: const Text('Mark all read'))),
        ],
      ),
      body: Obx(() {
        if (!controller.isLoggedIn.value) {
          return _message('Sign in to see your notifications',
              action: 'Sign in', onTap: controller.signIn);
        }
        if (controller.isLoading.value && controller.notifications.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error.value.isNotEmpty &&
            controller.notifications.isEmpty) {
          return _message(controller.error.value,
              action: 'Try again', onTap: controller.fetch);
        }
        if (controller.notifications.isEmpty) {
          return _message('No notifications yet');
        }

        return RefreshIndicator(
          onRefresh: controller.fetch,
          child: ListView.separated(
          padding: EdgeInsets.all(16.r),
          itemCount: controller.notifications.length +
              (controller.hasMore.value ? 1 : 0),
          separatorBuilder: (_, __) => SizedBox(height: 10.h),
          itemBuilder: (context, i) {
            if (i == controller.notifications.length) {
              return Obx(() => TextButton(
                    onPressed: controller.isLoadingMore.value
                        ? null
                        : controller.loadMore,
                    child: Text(controller.isLoadingMore.value
                        ? 'Loading...'
                        : 'Show older'),
                  ));
            }
            final n = controller.notifications[i];
            final isRead = n.isRead;

            return InkWell(
              onTap: () => controller.open(n),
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
                        color: _colorFor(n).withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_iconFor(n), color: _colorFor(n), size: 20),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title,
                              style: TextStyle(
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: _dark)),
                          SizedBox(height: 4.h),
                          Text(n.body,
                              style: TextStyle(fontSize: 12.sp, color: _grey, height: 1.4)),
                          SizedBox(height: 6.h),
                          Text(DateFormat('MMM d, h:mm a').format(n.createdAt),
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
        ));
      }),
    );
  }

  Widget _message(String text, {String? action, VoidCallback? onTap}) =>
      Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.notifications_off_outlined,
                  size: 56.sp, color: Colors.grey.shade300),
              SizedBox(height: 14.h),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: _dark)),
              if (action != null)
                TextButton(onPressed: onTap, child: Text(action)),
            ],
          ),
        ),
      );
}
