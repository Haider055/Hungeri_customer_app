import '../utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/AddressesController.dart';
import '../models/SavedAddress.dart';
import '../widgets/address_form.dart';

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
        final addresses = controller.book.addresses;
        final error = controller.book.error.value;
        if (controller.book.isLoading.value && addresses.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            Expanded(
              child: addresses.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.r),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.location_off_outlined,
                                size: 56.sp, color: Colors.grey.shade300),
                            SizedBox(height: 14.h),
                            Text(
                                error.isEmpty
                                    ? 'No saved addresses yet'
                                    : error,
                                textAlign: TextAlign.center,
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
                      itemCount: addresses.length,
                      separatorBuilder: (_, __) => SizedBox(height: 10.h),
                      itemBuilder: (context, i) {
                        final addr = addresses[i];
                        return _AddressCard(
                          address: addr,
                          onEdit: () => controller.edit(addr),
                          onSetDefault: () => controller.setDefault(addr),
                          onDelete: () => controller.delete(addr),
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
  final SavedAddress address;
  final VoidCallback onEdit;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;

  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onSetDefault,
    required this.onDelete,
  });

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  bool get isDefault => address.isDefault;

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
            child: Icon(addressIcon(address), color: _orange, size: 20),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(address.title,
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
                Text(address.oneLine,
                    style: TextStyle(fontSize: 12.sp, color: _grey)),
                if (address.instructions.isNotEmpty)
                  Text('Rider: ${address.instructions}',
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
                    onTap: onEdit,
                    child: Icon(Icons.edit_outlined,
                        size: 18.sp, color: Colors.grey.shade400),
                  ),
                  SizedBox(width: 18.w),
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
