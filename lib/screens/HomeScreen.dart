import '../utils/app_colors.dart';
import '../models/OrderModel.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:devstine_customer/Repositories/RestaurantRepository.dart';
import 'package:devstine_customer/controllers/HomeController.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/CartController.dart';
import '../controllers/MainController.dart';
import '../widgets/hungeri_logo.dart';
import '../widgets/restaurant_card.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_text_styles.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  static const Color _yellow = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);
  static const Color _bgGrey = Color(0xFFF5F5F5);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // Content scrolls behind the floating nav bar; the list ends with
      // room for it (see the last sliver).
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final active = controller.activeOrder.value;

          // ── Loading ──────────────────────────────────
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          // ── Error ────────────────────────────────────
          if (controller.error.value.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off_rounded, size: 48.sp, color: Colors.grey),
                  SizedBox(height: 12.h),
                  Text(controller.error.value,
                      style: AppText.small, textAlign: TextAlign.center),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: controller.refresh,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // ── Content ──────────────────────────────────
          // The header (logo, location, cart, profile) stays pinned at the
          // top; everything below it scrolls.
          return Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    // ── Active order banner (doesn't block ordering) ──
                    if (active != null)
                      SliverToBoxAdapter(
                          child: _buildActiveOrderBanner(active)),
                    const SliverToBoxAdapter(child: _SearchBar()),
                    SliverToBoxAdapter(child: _buildCategories()),
                    if (controller.deals.isNotEmpty)
                      SliverToBoxAdapter(child: _buildDeals()),
                    if (controller.popularRestaurants.isNotEmpty)
                      SliverToBoxAdapter(child: _buildPopularSection()),
                    SliverToBoxAdapter(child: _buildSectionHeader()),
                    SliverToBoxAdapter(child: _buildFilters()),
                    if (controller.isFilteringCuisine.value)
                      const SliverToBoxAdapter(
                          child: LinearProgressIndicator(minHeight: 2)),

                    // ✅ No nested Obx — already inside parent Obx
                    if (controller.filteredRestaurants.isEmpty)
                      SliverToBoxAdapter(child: _buildEmptyResults())
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => RestaurantCard(
                              restaurant: controller.filteredRestaurants[i]),
                          childCount: controller.filteredRestaurants.length,
                        ),
                      ),

                    SliverToBoxAdapter(
                        child: SizedBox(
                            height:
                                MediaQuery.of(context).padding.bottom + 16.h)),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ── Active order banner ───────────────────────────────────
  Widget _buildActiveOrderBanner(OrderModel active) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 8.h),
      child: Material(
        color: _yellow.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: controller.openActiveOrder,
          child: Padding(
            padding: EdgeInsets.all(12.r),
            child: Row(
              children: [
                Icon(Icons.delivery_dining_rounded,
                    size: 28.sp, color: _yellow),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order in progress',
                          style: AppText.small.copyWith(
                              fontWeight: FontWeight.w700, color: _dark)),
                      Text('${active.restaurantName} · ${active.statusLabel}',
                          style: AppText.small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Text('Track',
                    style: AppText.small
                        .copyWith(fontWeight: FontWeight.w700, color: _yellow)),
                const Icon(Icons.chevron_right_rounded, color: _yellow),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── App Bar ───────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 12.w, 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Centred on the screen: the header's padding is 20 left / 12
          // right, so 8 more on the right balances it.
          Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: Center(child: HungeriLogo(height: 26.h)),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => controller.openLocationPicker(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Deliver to ',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                          Icon(Icons.keyboard_arrow_down_rounded,
                              color: _yellow, size: 20.sp),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      // ✅ No nested Obx — plain Text, parent Obx handles reactivity
                      Text(
                        controller.place?.addressLine ??
                            'Set your delivery location',
                        style: TextStyle(fontSize: 12.sp, color: _grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              _buildCartButton(),
              SizedBox(width: 10.w),
              _buildProfileButton(),
            ],
          ),
        ],
      ),
    );
  }

  // ── Profile button ──────────────────────────────────────────
  Widget _buildProfileButton() {
    return GestureDetector(
      onTap: () => MainController.openTab(MainController.account),
      child: Container(
        width: 38.w,
        height: 38.h,
        decoration: const BoxDecoration(
          color: _bgGrey,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.person_outline_rounded, color: _dark, size: 20.sp),
      ),
    );
  }

  // ── Cart button with item-count badge ──────────────────────
  Widget _buildCartButton() {
    final cart = Get.find<CartController>();
    return GestureDetector(
      onTap: () => MainController.openTab(MainController.cart),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38.w,
            height: 38.h,
            decoration: const BoxDecoration(
              color: _bgGrey,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.shopping_bag_outlined, color: _dark, size: 19.sp),
          ),
          Positioned(
            top: -4.h,
            right: -4.w,
            child: Obx(() {
              final count = cart.itemCount;
              if (count == 0) return const SizedBox.shrink();
              return Container(
                padding: EdgeInsets.all(4.r),
                constraints: BoxConstraints(minWidth: 18.w, minHeight: 18.h),
                decoration: const BoxDecoration(
                  color: _yellow,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Category circles ───────────────────────────────────────
  Widget _buildCategories() {
    return SizedBox(
      height: 90.h,
      // Obx here reacts to the categories list itself (populated from the
      // API); selection state is read per-item below.
      child: Obx(() {
        final categories = controller.categories;
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: categories.length,
          separatorBuilder: (_, __) => SizedBox(width: 14.w),
          // Each item gets its own Obx — ListView.separated's itemBuilder
          // runs lazily during layout, outside the scope a wrapping Obx can
          // track, so the reactive read has to live inside each item instead.
          itemBuilder: (context, i) => Obx(() {
            final selected = controller.selectedCategoryIndex.value == i;
            final category = categories[i];
            return GestureDetector(
              onTap: () => controller.selectCategory(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56.w,
                    height: 56.h,
                    padding: EdgeInsets.all(selected ? 2.5.r : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? _yellow : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: category.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: _bgGrey),
                        errorWidget: (_, __, ___) => Container(
                          color: _bgGrey,
                          child: Icon(Icons.restaurant_rounded,
                              color: _grey, size: 22.sp),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    category.name,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? _dark : _grey,
                    ),
                  ),
                ],
              ),
            );
          }),
        );
      }),
    );
  }

  // ── Empty search / category results ────────────────────────
  Widget _buildEmptyResults() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 48.h, horizontal: 24.w),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded,
              size: 44.sp, color: Colors.grey.shade300),
          SizedBox(height: 12.h),
          Text(
              controller.nothingDelivers
                  ? 'No restaurants deliver here yet'
                  : 'No restaurants found',
              style: TextStyle(
                  fontSize: 15.sp, fontWeight: FontWeight.w700, color: _dark)),
          SizedBox(height: 6.h),
          if (controller.nothingDelivers)
            TextButton(
                onPressed: controller.showEverywhere,
                child: const Text('Show all restaurants'))
          else
            Text('Try a different category or fewer filters',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.sp, color: _grey)),
        ],
      ),
    );
  }

  // ── Restaurants with a running deal (GET /restaurants/deals) ──
  Widget _buildDeals() => _carousel('Deals for you', controller.deals);

  // ── Most popular restaurants (horizontal) ───────────────────
  Widget _buildPopularSection() =>
      _carousel('Most Popular', controller.popularRestaurants);

  Widget _carousel(String title, List<RestaurantModel> list) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
              color: _dark,
            ),
          ),
        ),
        SizedBox(
          height: 218.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            itemCount: list.length,
            separatorBuilder: (_, __) => SizedBox(width: 12.w),
            itemBuilder: (context, i) =>
                _PopularRestaurantCard(restaurant: list[i]),
          ),
        ),
      ],
    );
  }

  // ── Sort and filters ──────────────────────────────────────
  static const _sorts = {
    null: 'Recommended',
    'distance': 'Nearest',
    'rating': 'Top rated',
    'delivery_time': 'Fastest',
    'delivery_fee': 'Lowest delivery fee',
  };

  Widget _buildFilters() {
    final f = controller.filters.value;
    RestaurantFilters change(
            {bool? openNow, bool? freeDelivery, bool? hasDeals}) =>
        RestaurantFilters(
            sort: f.sort,
            openNow: openNow ?? f.openNow,
            freeDelivery: freeDelivery ?? f.freeDelivery,
            hasDeals: hasDeals ?? f.hasDeals);

    Widget chip(String label, bool on, RestaurantFilters next) => Padding(
          padding: EdgeInsets.only(left: 8.w),
          child: FilterChip(
            label: Text(label, style: TextStyle(fontSize: 12.sp)),
            selected: on,
            selectedColor: _yellow.withValues(alpha: 0.2),
            onSelected: (_) => controller.setFilters(next),
          ),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
      child: Row(
        children: [
          PopupMenuButton<String>(
            initialValue: f.sort ?? '',
            onSelected: (sort) => controller.setFilters(RestaurantFilters(
                sort: sort.isEmpty ? null : sort,
                openNow: f.openNow,
                freeDelivery: f.freeDelivery,
                hasDeals: f.hasDeals)),
            itemBuilder: (_) => [
              for (final s in _sorts.entries)
                // The nearest needs a place to measure from.
                if (s.key != 'distance' || controller.place != null)
                  PopupMenuItem(value: s.key ?? '', child: Text(s.value)),
            ],
            child: Chip(
              avatar: Icon(Icons.swap_vert_rounded, size: 16.sp),
              label: Text(_sorts[f.sort]!, style: TextStyle(fontSize: 12.sp)),
            ),
          ),
          chip('Open now', f.openNow, change(openNow: !f.openNow)),
          chip('Free delivery', f.freeDelivery,
              change(freeDelivery: !f.freeDelivery)),
          chip('Deals', f.hasDeals, change(hasDeals: !f.hasDeals)),
        ],
      ),
    );
  }

  // ── Section header ────────────────────────────────────────
  Widget _buildSectionHeader() {
    return Padding(
      key: controller.restaurantsSectionKey,
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Near You',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.w800,
              color: _dark,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Search bar — highlights on focus and gives a real tap target to the
// clear button, so it reads clearly as an interactive control. ─────────────
/// Looks like a search field; tapping it opens the search screen.
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  static const Color _yellow = AppColors.primary;
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: () => MainController.openTab(MainController.search),
          child: Ink(
            height: 50.h,
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: _yellow, size: 21.sp),
                SizedBox(width: 10.w),
                Text('Search restaurants or food',
                    style: TextStyle(fontSize: 14.sp, color: _grey)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Popular restaurant card (horizontal carousel) ───────────────────────────
class _PopularRestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  const _PopularRestaurantCard({required this.restaurant});

  static const Color _yellow = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.restaurant, arguments: restaurant),
      child: Container(
        width: 130.w,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: Colors.grey.shade300, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(16.r)),
                  child: CachedNetworkImage(
                    imageUrl: restaurant.coverUrl ??
                        'https://picsum.photos/seed/${restaurant.id}/400/300',
                    height: 150.h,
                    width: 130.w,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      height: 150.h,
                      color: Colors.grey.shade200,
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 150.h,
                      color: Colors.grey.shade200,
                      child: Icon(Icons.restaurant,
                          color: Colors.grey, size: 28.sp),
                    ),
                  ),
                ),
                if (!restaurant.isActive)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16.r)),
                      child: Container(
                        color: Colors.black45,
                        alignment: Alignment.center,
                        child: Text('Closed',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.sp)),
                      ),
                    ),
                  ),
                if (restaurant.dealBadges.isNotEmpty)
                  Positioned(
                    bottom: 8.h,
                    left: 8.w,
                    right: 8.w,
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: DealBadge(restaurant.dealBadges.first)),
                  ),
                Positioned(
                  top: 8.h,
                  left: 8.w,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, size: 12.sp, color: _yellow),
                        SizedBox(width: 2.w),
                        Text(restaurant.displayRating,
                            style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: _dark)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(restaurant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: _dark)),
                  SizedBox(height: 3.h),
                  Row(children: [
                    Icon(Icons.access_time_rounded, size: 11.sp, color: _grey),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(
                        restaurant.timeDisplay,
                        style: TextStyle(fontSize: 10.5.sp, color: _grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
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
