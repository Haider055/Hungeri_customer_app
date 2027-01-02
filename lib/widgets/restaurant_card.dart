import '../utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../models/RestaurantModel.dart';
import '../routes/app_routes.dart';
import 'favourite_button.dart';

/// The restaurant card from the home screen's list: cover image, name,
/// rating, cuisines, time and delivery fee. Also used by the search screen
/// so restaurants look the same everywhere.
class RestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;

  /// Defaults to opening the restaurant.
  final VoidCallback? onTap;

  const RestaurantCard({super.key, required this.restaurant, this.onTap});

  static const Color _yellow = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ??
          () => Get.toNamed(AppRoutes.restaurant, arguments: restaurant),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Cover image ──────────────────────────
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: CachedNetworkImage(
                    imageUrl: restaurant.coverUrl ??
                        'https://picsum.photos/seed/${restaurant.id}/600/300',
                    height: 180.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      height: 180.h,
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 180.h,
                      color: Colors.grey.shade200,
                      child: Icon(Icons.restaurant,
                          color: Colors.grey, size: 40.sp),
                    ),
                  ),
                ),

                // The restaurant's own running deal, if it has one.
                if (restaurant.dealBadges.isNotEmpty)
                  Positioned(
                    top: 12.h,
                    left: 12.w,
                    child: DealBadge(restaurant.dealBadges.first),
                  ),

                // Closed overlay
                if (!restaurant.isActive)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16.r),
                      child: Container(
                        color: Colors.black45,
                        child: Center(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16.w, vertical: 8.h),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text('Closed',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.sp,
                                )),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 6.h,
                  right: 6.w,
                  child: FavouriteButton(restaurant),
                ),
              ],
            ),
            SizedBox(height: 8.h),

            // ── Info ───────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          restaurant.name,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: _dark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Icon(Icons.star_rounded, size: 15.sp, color: _yellow),
                      SizedBox(width: 2.w),
                      Text(
                        restaurant.displayRating,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                    ],
                  ),
                  if (restaurant.description != null &&
                      restaurant.description!.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      restaurant.description!,
                      style: TextStyle(fontSize: 12.sp, color: _grey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  SizedBox(height: 5.h),
                  Row(children: [
                    Icon(Icons.access_time_rounded, size: 13.sp, color: _grey),
                    SizedBox(width: 3.w),
                    Text(
                      restaurant.timeDisplay,
                      style: TextStyle(fontSize: 12.sp, color: _grey),
                    ),
                    SizedBox(width: 12.w),
                    Icon(Icons.delivery_dining_outlined,
                        size: 14.sp, color: _grey),
                    SizedBox(width: 3.w),
                    Text(
                      restaurant.deliveryFeeDisplay,
                      style: TextStyle(fontSize: 12.sp, color: _grey),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Rs 150 off" on a restaurant's picture.
class DealBadge extends StatelessWidget {
  const DealBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: const Color(0xFF34C759),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
