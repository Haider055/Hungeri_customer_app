import '../utils/app_colors.dart';
import 'package:devstine_customer/controllers/LocationController.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationPickerScreen extends GetView<LocationController> {
  const LocationPickerScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ── Full screen map ───────────────────────────
          Obx(() => GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: LatLng(controller.lat.value, controller.lng.value),
                  zoom: 15,
                ),
                cameraTargetBounds:
                    CameraTargetBounds(LocationController.sargodhaBounds),
                minMaxZoomPreference: const MinMaxZoomPreference(10, 20),
                onMapCreated: controller.onMapCreated,
                onCameraMove: controller.onCameraMove,
                onCameraIdle: controller.onCameraIdle,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
              )),

          // ── Centre pin ────────────────────────────────
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Obx(() => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.location_pin,
                        size: controller.isDragging.value ? 52.sp : 44.sp,
                        color: _orange,
                      ),
                    )),
                Container(
                  width: 14.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(height: 180.h),
              ],
            ),
          ),

          // ── Top search bar ────────────────────────────
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, size: 22),
                        color: _dark,
                        onPressed: Get.back,
                      ),
                      Expanded(
                        child: TextField(
                          controller: controller.searchTextController,
                          onChanged: controller.onSearchChanged,
                          onSubmitted: (_) => controller.searchAddress(),
                          style: TextStyle(
                              fontSize: 14.sp,
                              color: _dark,
                              fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: 'Search for area, street name...',
                            hintStyle: TextStyle(fontSize: 13.sp, color: _grey),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                EdgeInsets.symmetric(vertical: 14.h),
                          ),
                        ),
                      ),
                      Obx(() => controller.searchQuery.value.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              color: _grey,
                              onPressed: controller.clearSearch,
                            )
                          : IconButton(
                              icon: const Icon(Icons.search, size: 20),
                              color: _grey,
                              onPressed: controller.searchAddress,
                            )),
                    ]),

                    // Search suggestions dropdown
                    Obx(() {
                      if (controller.suggestions.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Divider(height: 1, color: Colors.grey.shade200),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: controller.suggestions.length,
                            separatorBuilder: (_, __) =>
                                Divider(height: 1, color: Colors.grey.shade100),
                            itemBuilder: (_, i) {
                              final s = controller.suggestions[i];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.location_on_outlined,
                                    color: _orange, size: 20),
                                title: Text(s['title'] ?? '',
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: _dark,
                                    )),
                                subtitle: Text(s['subtitle'] ?? '',
                                    style: TextStyle(
                                        fontSize: 11.sp, color: _grey),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                onTap: () => controller.selectSuggestion(s),
                              );
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),

          // ── GPS button ────────────────────────────────
          Positioned(
            right: 16.w,
            bottom: 280.h,
            child: GestureDetector(
              onTap: controller.goToMyLocation,
              child: Container(
                width: 48.w,
                height: 48.h,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Obx(() => Icon(
                      controller.isLocating.value
                          ? Icons.gps_not_fixed
                          : Icons.gps_fixed,
                      color: controller.isLocating.value ? _orange : _dark,
                      size: 22,
                    )),
              ),
            ),
          ),

          // ── Bottom sheet ──────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24.r),
                  topRight: Radius.circular(24.r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Padding(
                    padding: EdgeInsets.only(top: 12.h),
                    child: Center(
                      child: Container(
                        width: 40.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // ── Current map pin address ───────────
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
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
                          child: const Icon(Icons.location_on_rounded,
                              color: _orange, size: 20),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Obx(() => controller.isReverseGeocoding.value
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                        height: 14.h,
                                        width: 180.w,
                                        decoration: BoxDecoration(
                                            color: Colors.grey.shade200,
                                            borderRadius:
                                                BorderRadius.circular(4.r))),
                                    SizedBox(height: 6.h),
                                    Container(
                                        height: 12.h,
                                        width: 120.w,
                                        decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius:
                                                BorderRadius.circular(4.r))),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Delivery location',
                                      style: TextStyle(
                                          fontSize: 11.sp,
                                          color: _grey,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    SizedBox(height: 3.h),
                                    Text(
                                      controller
                                              .selectedAddress.value.isNotEmpty
                                          ? controller.selectedAddress.value
                                          : 'Move map to set location',
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.w600,
                                        color: _dark,
                                        height: 1.3,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (controller
                                        .selectedCity.value.isNotEmpty)
                                      Text(
                                        controller.selectedCity.value,
                                        style: TextStyle(
                                            fontSize: 12.sp, color: _grey),
                                      ),
                                  ],
                                )),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),

                  Divider(height: 1, color: Colors.grey.shade100),

                  // ── Saved addresses list ──────────────
                  Obx(() {
                    final saved = controller.savedAddresses;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Use current location option
                        _AddressOption(
                          icon: Icons.my_location_rounded,
                          iconBg: Colors.blue.shade50,
                          iconColor: Colors.blue,
                          title: 'Use current location',
                          subtitle: 'Detect my GPS location',
                          isSelected: controller.selectedIndex.value == -1,
                          onTap: () => controller.selectCurrentLocation(),
                        ),

                        if (saved.isNotEmpty) ...[
                          Divider(
                              height: 1,
                              indent: 20.w,
                              endIndent: 20.w,
                              color: Colors.grey.shade100),

                          // Saved address items
                          ...saved.asMap().entries.map((entry) {
                            final i = entry.key;
                            final addr = entry.value;
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _AddressOption(
                                  icon: addr['label'] == 'Home'
                                      ? Icons.home_outlined
                                      : addr['label'] == 'Work'
                                          ? Icons.work_outline
                                          : Icons.location_on_outlined,
                                  iconBg: _orange.withOpacity(0.08),
                                  iconColor: _orange,
                                  title: addr['label'] ?? 'Address',
                                  subtitle: addr['address'] ?? '',
                                  isSelected:
                                      controller.selectedIndex.value == i,
                                  isDefault: addr['isDefault'] == true,
                                  onTap: () => controller.selectSavedAddress(i),
                                  onDelete: () => controller.deleteAddress(i),
                                ),
                                if (i < saved.length - 1)
                                  Divider(
                                      height: 1,
                                      indent: 20.w,
                                      endIndent: 20.w,
                                      color: Colors.grey.shade100),
                              ],
                            );
                          }),
                        ],

                        // Add new address
                        Divider(height: 1, color: Colors.grey.shade100),
                        InkWell(
                          onTap: controller.addNewAddress,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 20.w, vertical: 14.h),
                            child: Row(children: [
                              Container(
                                width: 36.w,
                                height: 36.h,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: const Icon(Icons.add,
                                    color: _dark, size: 20),
                              ),
                              SizedBox(width: 14.w),
                              Text('Add new address',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                    color: _dark,
                                  )),
                            ]),
                          ),
                        ),
                      ],
                    );
                  }),

                  // ── Confirm button ────────────────────
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 28.h),
                    child: Obx(() => SizedBox(
                          width: double.infinity,
                          height: 52.h,
                          child: ElevatedButton(
                            onPressed: controller.selectedAddress.value.isEmpty
                                ? null
                                : controller.confirmLocation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _orange,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: _orange.withOpacity(0.4),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: controller.isConfirming.value
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2.5))
                                : Text('Confirm location',
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w700,
                                    )),
                          ),
                        )),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Reusable address option tile ──────────────────────────────────────────────
class _AddressOption extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isSelected;
  final bool isDefault;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  const _AddressOption({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
    this.isDefault = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: isSelected ? _orange.withOpacity(0.04) : Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        child: Row(
          children: [
            // Icon
            Container(
              width: 36.w,
              height: 36.h,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            SizedBox(width: 14.w),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(title,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: _dark,
                        )),
                    if (isDefault) ...[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: _orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Text('Default',
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w600,
                              color: _orange,
                            )),
                      ),
                    ],
                  ]),
                  if (subtitle.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(subtitle,
                        style: TextStyle(fontSize: 12.sp, color: _grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),

            // Right side — selected check or delete
            if (isSelected)
              Container(
                width: 22.w,
                height: 22.h,
                decoration: const BoxDecoration(
                  color: _orange,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              )
            else if (onDelete != null)
              GestureDetector(
                onTap: onDelete,
                child: Icon(Icons.delete_outline,
                    color: Colors.grey.shade400, size: 20),
              ),
          ],
        ),
      ),
    );
  }
}
