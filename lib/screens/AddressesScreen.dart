import '../utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/AddressesController.dart';

class AddressesScreen extends GetView<AddressesController> {
  const AddressesScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);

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
        title: Text('Saved addresses',
            style: TextStyle(
                color: _dark, fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            Expanded(
              child: controller.addresses.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.r),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.location_off_outlined,
                                size: 56.sp, color: Colors.grey.shade300),
                            SizedBox(height: 14.h),
                            Text('No saved addresses yet',
                                style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w700,
                                    color: _dark)),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.all(16.r),
                      itemCount: controller.addresses.length,
                      separatorBuilder: (_, __) => SizedBox(height: 10.h),
                      itemBuilder: (context, i) {
                        final addr = controller.addresses[i];
                        return _AddressCard(
                          label: addr['label'] ?? 'Address',
                          address: addr['address'] ?? '',
                          city: addr['city'] ?? '',
                          isDefault: addr['isDefault'] == true,
                          onSetDefault: () => controller.setDefault(i),
                          onDelete: () => controller.deleteAddress(i),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                child: SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _orange),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r)),
                    ),
                    onPressed: controller.addNewAddress,
                    icon: const Icon(Icons.add, color: _orange),
                    label: Text('Add new address',
                        style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: _orange)),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final String label;
  final String address;
  final String city;
  final bool isDefault;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;

  const _AddressCard({
    required this.label,
    required this.address,
    required this.city,
    required this.isDefault,
    required this.onSetDefault,
    required this.onDelete,
  });

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  IconData get _icon {
    switch (label) {
      case 'Home':
        return Icons.home_outlined;
      case 'Work':
        return Icons.work_outline;
      default:
        return Icons.location_on_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
            color: isDefault ? _orange : Colors.grey.shade100, width: isDefault ? 1.5 : 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.h,
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(_icon, color: _orange, size: 20),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 14.sp, fontWeight: FontWeight.w700, color: _dark)),
                  if (isDefault) ...[
                    SizedBox(width: 6.w),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: _orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      child: Text('Default',
                          style: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w600,
                              color: _orange)),
                    ),
                  ],
                ]),
                SizedBox(height: 4.h),
                Text('$address${city.isNotEmpty ? ', $city' : ''}',
                    style: TextStyle(fontSize: 12.sp, color: _grey)),
                SizedBox(height: 8.h),
                Row(children: [
                  if (!isDefault)
                    GestureDetector(
                      onTap: onSetDefault,
                      child: Text('Set as default',
                          style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: _orange)),
                    ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onDelete,
                    child: Icon(Icons.delete_outline,
                        size: 18.sp, color: Colors.grey.shade400),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
