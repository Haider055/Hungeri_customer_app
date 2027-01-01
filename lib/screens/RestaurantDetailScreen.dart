import '../utils/app_colors.dart';
import '../utils/format.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/RestaurantDetailController.dart';
import '../models/CartModel.dart';
import '../models/MenuModel.dart';
import '../routes/app_routes.dart';
import '../widgets/favourite_button.dart';
import 'RestaurantReviewsScreen.dart';

class RestaurantDetailScreen extends GetView<RestaurantDetailController> {
  const RestaurantDetailScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);
  static const double _tabBarHeight = 46;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error.value.isNotEmpty ||
            controller.restaurant.value == null) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.r),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline_rounded, size: 44.sp, color: _grey),
                  SizedBox(height: 10.h),
                  Text(controller.error.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _grey, fontSize: 13.sp)),
                ],
              ),
            ),
          );
        }

        final r = controller.restaurant.value!;
        controller.pinnedTop =
            MediaQuery.of(context).padding.top + kToolbarHeight + _tabBarHeight;

        return Stack(
          children: [
            CustomScrollView(
              controller: controller.scrollController,
              slivers: [
                // ── Cover image + app bar ────────────────
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 220.h,
                  backgroundColor: Colors.white,
                  elevation: 0,
                  leading: _circleIcon(Icons.arrow_back, onTap: Get.back),
                  actions: [
                    FavouriteButton(r),
                    SizedBox(width: 12.w),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: r.coverUrl ??
                              'https://picsum.photos/seed/${r.id}/800/400',
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              Container(color: Colors.grey.shade200),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.0),
                                Colors.black.withOpacity(0.45),
                              ],
                            ),
                          ),
                        ),
                        if (!r.isActive)
                          Container(
                            color: Colors.black45,
                            alignment: Alignment.center,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 16.w, vertical: 8.h),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(r.closedReason ?? 'Currently closed',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.sp)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // ── Restaurant info ───────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.name,
                            style: TextStyle(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.w800,
                                color: _dark)),
                        if (r.description != null) ...[
                          SizedBox(height: 4.h),
                          Text(r.description!,
                              style: TextStyle(fontSize: 13.sp, color: _grey)),
                        ],
                        SizedBox(height: 12.h),
                        InkWell(
                          onTap: () => Get.to(
                              () => RestaurantReviewsScreen(restaurant: r)),
                          child: Row(children: [
                          Icon(Icons.star_rounded, size: 18.sp, color: _orange),
                          SizedBox(width: 3.w),
                          Text(r.displayRating,
                              style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                  color: _dark)),
                          Text(' (${r.reviewsCount}) ›',
                              style: TextStyle(fontSize: 12.sp, color: _grey)),
                          SizedBox(width: 14.w),
                          Icon(Icons.access_time_rounded,
                              size: 15.sp, color: _grey),
                          SizedBox(width: 3.w),
                          Text(
                              r.timeDisplay,
                              style: TextStyle(fontSize: 12.sp, color: _grey)),
                          SizedBox(width: 14.w),
                          Icon(Icons.delivery_dining_outlined,
                              size: 16.sp, color: _grey),
                          SizedBox(width: 3.w),
                          Expanded(
                            child: Text(r.deliveryFeeDisplay,
                                style: TextStyle(fontSize: 12.sp, color: _grey),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ])),
                        if (r.deliversToYou == false) ...[
                          SizedBox(height: 8.h),
                          Text(
                              'Doesn\'t deliver to your address. You can '
                              'still collect your order.',
                              style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red.shade700)),
                        ],
                        for (final d in r.deals) ...[
                          SizedBox(height: 8.h),
                          Row(children: [
                            Icon(Icons.local_offer_outlined,
                                size: 15.sp, color: AppColors.success),
                            SizedBox(width: 5.w),
                            Expanded(
                              child: Text(
                                  [
                                    d.badge,
                                    if (d.minOrder > 0)
                                      'from Rs ${fmtMoney(d.minOrder)}',
                                    d.code == null
                                        ? 'applied at checkout'
                                        : 'code ${d.code}',
                                  ].join(' · '),
                                  style: TextStyle(
                                      fontSize: 12.5.sp, color: _dark)),
                            ),
                          ]),
                        ],
                        if (r.minOrderValue > 0) ...[
                          SizedBox(height: 6.h),
                          Text('Min. order Rs ${fmtMoney(r.minOrderValue)}',
                              style: TextStyle(fontSize: 12.sp, color: _grey)),
                        ],
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Divider(
                      height: 24.h,
                      thickness: 6,
                      color: const Color(0xFFF5F5F5)),
                ),

                // ── Category chips (sticky) ───────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _CategoryHeaderDelegate(
                    child: _buildCategoryChips(),
                  ),
                ),

                // ── Menu sections ──────────────────────────
                ...List.generate(controller.categories.length, (i) {
                  final cat = controller.categories[i];
                  return SliverToBoxAdapter(
                    key: controller.categoryKeys[i],
                    child: _CategorySection(category: cat),
                  );
                }),

                SliverToBoxAdapter(child: SizedBox(height: 100.h)),
              ],
            ),

            // ── Sticky "View cart" bar ─────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Obx(() {
                final cart = controller.cart;
                final show = !cart.isEmpty && cart.restaurant.value?.id == r.id;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, animation) {
                    final curved = CurvedAnimation(
                        parent: animation, curve: Curves.easeOutBack);
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 1),
                        end: Offset.zero,
                      ).animate(curved),
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: !show
                      ? const SizedBox.shrink(key: ValueKey('view-cart-empty'))
                      : const _ViewCartBar(key: ValueKey('view-cart-filled')),
                );
              }),
            ),
          ],
        );
      }),
    );
  }

  Widget _circleIcon(IconData icon, {required VoidCallback onTap}) {
    return Padding(
      padding: EdgeInsets.only(left: 12.w),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36.w,
          height: 36.h,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.35),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 18.sp),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Obx(() {
      final selectedIndex = controller.selectedCategoryIndex.value;
      return Container(
        height: _tabBarHeight,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFEDEDED))),
        ),
        child: SingleChildScrollView(
          key: controller.tabBarKey,
          controller: controller.tabScrollController,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Row(
            children: List.generate(controller.categories.length, (i) {
              final selected = selectedIndex == i;
              return GestureDetector(
                key: controller.tabKeys.length > i
                    ? controller.tabKeys[i]
                    : null,
                behavior: HitTestBehavior.opaque,
                onTap: () => controller.selectCategory(i),
                child: Container(
                  height: _tabBarHeight,
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                          color: selected ? _orange : Colors.transparent,
                          width: 3),
                    ),
                  ),
                  child: Text(controller.categories[i].name,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? _dark : _grey,
                      )),
                ),
              );
            }),
          ),
        ),
      );
    });
  }
}

// ── Sticky "View cart" bar — scales down on press, and its badge/price
// animate whenever the cart contents change. ─────────────────────────
class _ViewCartBar extends StatefulWidget {
  const _ViewCartBar({super.key});

  @override
  State<_ViewCartBar> createState() => _ViewCartBarState();
}

class _ViewCartBarState extends State<_ViewCartBar>
    with SingleTickerProviderStateMixin {
  static const Color _orange = AppColors.primary;
  double _scale = 1;

  late final AnimationController _pulseController;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) => setState(() => _scale = pressed ? 0.97 : 1);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RestaurantDetailController>();
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
        child: GestureDetector(
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: () => Get.toNamed(AppRoutes.cart),
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) =>
                Transform.scale(scale: _pulse.value, child: child),
            child: AnimatedScale(
              scale: _scale,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: Container(
                height: 56.h,
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                decoration: BoxDecoration(
                  color: _orange,
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                        color: _orange.withOpacity(0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: Obx(() {
                  final cart = controller.cart;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 8.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: Text('${cart.itemCount}',
                                key: ValueKey(cart.itemCount),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Text('View cart',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700)),
                      ]),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                                    begin: const Offset(0, 0.4),
                                    end: Offset.zero)
                                .animate(anim),
                            child: child,
                          ),
                        ),
                        child: Text(
                          'Rs ${fmtMoneyOr(cart.subtotal)}',
                          key: ValueKey(cart.subtotal),
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _CategoryHeaderDelegate({required this.child});

  @override
  double get minExtent => RestaurantDetailScreen._tabBarHeight;
  @override
  double get maxExtent => RestaurantDetailScreen._tabBarHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _CategoryHeaderDelegate oldDelegate) => true;
}

class _CategorySection extends StatelessWidget {
  final MenuCategoryModel category;
  const _CategorySection({required this.category});

  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(category.name,
              style: TextStyle(
                  fontSize: 17.sp, fontWeight: FontWeight.w800, color: _dark)),
          if (category.description != null &&
              category.description!.isNotEmpty) ...[
            SizedBox(height: 3.h),
            Text(category.description!,
                style: TextStyle(fontSize: 12.sp, color: _grey)),
          ],
          if (category.servedFrom != null && category.servedUntil != null) ...[
            SizedBox(height: 3.h),
            Row(children: [
              Icon(Icons.schedule_rounded, size: 12.sp, color: _grey),
              SizedBox(width: 4.w),
              Text('Served ${category.servedFrom}–${category.servedUntil}',
                  style: TextStyle(fontSize: 11.sp, color: _grey)),
            ]),
          ],
          SizedBox(height: 6.h),
          ...category.items.map((item) => _MenuItemTile(item: item)),
        ],
      ),
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  final MenuItemModel item;
  const _MenuItemTile({required this.item});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RestaurantDetailController>();

    return InkWell(
      onTap:
          item.canOrderNow ? () => _openItemSheet(context, controller) : null,
      child: Opacity(
        opacity: item.canOrderNow ? 1 : 0.45,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.isFeatured || item.tags.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(bottom: 4.h),
                        child: Wrap(spacing: 4.w, runSpacing: 4.h, children: [
                          if (item.isFeatured) _tag('Popular', _orange),
                          ...item.tags.map((t) => _tag(t, _grey)),
                        ]),
                      ),
                    Row(children: [
                      if (item.isVegetarian) ...[
                        _dietMarker(Colors.green),
                        SizedBox(width: 5.w),
                      ],
                      if (item.isSpicy) ...[
                        Icon(Icons.local_fire_department_rounded,
                            size: 13.sp, color: Colors.red.shade400),
                        SizedBox(width: 3.w),
                      ],
                      Expanded(
                        child: Text(item.name,
                            style: TextStyle(
                                fontSize: 15.0.sp,
                                fontWeight: FontWeight.w700,
                                color: _dark)),
                      ),
                    ]),
                    SizedBox(height: 6.h),
                    Row(children: [
                      Text(item.priceDisplay,
                          style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w500,
                              color: _dark)),
                      if (item.hasDiscount) ...[
                        SizedBox(width: 6.w),
                        Text(
                          'Rs ${fmtMoney(item.compareAtPriceValue!)}',
                          style: TextStyle(
                              fontSize: 12.sp,
                              color: _grey,
                              decoration: TextDecoration.lineThrough),
                        ),
                      ],
                    ]),
                    if (item.description != null) ...[
                      SizedBox(height: 4.h),
                      Text(item.description!,
                          style: TextStyle(fontSize: 12.sp, color: _grey),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                    if (item.unavailableReason case final reason?) ...[
                      SizedBox(height: 4.h),
                      Text(reason,
                          style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade400)),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              ClipRRect(
                borderRadius: BorderRadius.circular(10.r),
                child: item.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        width: 84.w,
                        height: 84.h,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                            width: 84.w,
                            height: 84.h,
                            color: Colors.grey.shade100),
                        errorWidget: (_, __, ___) => Container(
                          width: 84.w,
                          height: 84.h,
                          color: Colors.grey.shade100,
                          child: Icon(Icons.restaurant_menu,
                              color: Colors.grey.shade300, size: 28.sp),
                        ),
                      )
                    : Container(
                        width: 84.w,
                        height: 84.h,
                        color: Colors.grey.shade100,
                        child: Icon(Icons.restaurant_menu,
                            color: Colors.grey.shade300, size: 28.sp),
                      ),
              ),
              SizedBox(width: 8.w),
              Obx(() {
                final qty = controller.cart.quantityOf(item.id);
                return Container(
                  width: 28.w,
                  height: 28.h,
                  decoration: BoxDecoration(
                    color: qty > 0 ? _orange : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: qty > 0 ? _orange : Colors.grey.shade300),
                  ),
                  child: Icon(Icons.add,
                      size: 16.sp, color: qty > 0 ? Colors.white : _dark),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _openItemSheet(
      BuildContext context, RestaurantDetailController controller) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItemDetailSheet(item: item, controller: controller),
    );
  }

  Widget _tag(String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4.r),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 10.sp, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Widget _dietMarker(Color color) {
    return Container(
      width: 12.w,
      height: 12.h,
      padding: EdgeInsets.all(1.5.r),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.2),
        borderRadius: BorderRadius.circular(2.r),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class _ItemDetailSheet extends StatefulWidget {
  final MenuItemModel item;
  final RestaurantDetailController controller;
  const _ItemDetailSheet({required this.item, required this.controller});

  @override
  State<_ItemDetailSheet> createState() => _ItemDetailSheetState();
}

class _ItemDetailSheetState extends State<_ItemDetailSheet> {
  int quantity = 1;
  final noteController = TextEditingController();

  // groupId -> one Set<optionId> per round (round count == group.picks)
  late final Map<String, List<Set<String>>> _selections;

  /// The chosen size; null until the customer picks one.
  MenuVariantModel? _size;

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  void initState() {
    super.initState();
    _selections = {
      for (final g in widget.item.optionGroups)
        g.id: List.generate(g.picks, (_) => <String>{}),
    };
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  void _toggleOption(
      MenuOptionGroupModel group, int round, MenuOptionModel option) {
    setState(() {
      final set = _selections[group.id]![round];
      if (set.contains(option.id)) {
        set.remove(option.id);
      } else if (group.isSingleChoice) {
        set
          ..clear()
          ..add(option.id);
      } else if (set.length < group.maxSelect) {
        set.add(option.id);
      }
    });
  }

  bool get _isValid {
    if (widget.item.hasSizes && _size == null) return false;
    for (final g in widget.item.optionGroups) {
      if (!g.isRequired) continue;
      for (final set in _selections[g.id]!) {
        if (set.length < g.effectiveMinSelect) return false;
      }
    }
    return true;
  }

  double get _unitPrice {
    var choice = 0.0;
    for (final g in widget.item.optionGroups) {
      for (final set in _selections[g.id]!) {
        for (final o in g.options) {
          if (set.contains(o.id)) choice += o.priceDelta;
        }
      }
    }
    // Base (or the chosen size) + chosen options — the same sum the server charges (Chiken
    // fajita pizza 500 + Large 1,500 = 2,000). Only a preview before the
    // item is in the cart; once added, the cart shows the quote's price.
    return (_size?.price ?? widget.item.price) + choice;
  }

  List<SelectedOptionRound> _buildSelections() {
    final result = <SelectedOptionRound>[];
    for (final g in widget.item.optionGroups) {
      final rounds = _selections[g.id]!;
      for (var i = 0; i < rounds.length; i++) {
        final ids = rounds[i];
        if (ids.isEmpty) continue;
        result.add(SelectedOptionRound(
          group: g,
          roundIndex: i,
          options: g.options.where((o) => ids.contains(o.id)).toList(),
        ));
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24.r), topRight: Radius.circular(24.r)),
      ),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      // Clear of the keyboard and the system navigation bar.
      padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          MediaQuery.of(context).viewInsets.bottom +
              MediaQuery.of(context).padding.bottom +
              20.h),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 18.h),
            if (item.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14.r),
                child: CachedNetworkImage(
                  imageUrl: item.imageUrl!,
                  width: double.infinity,
                  height: 160.h,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) =>
                      Container(height: 160.h, color: Colors.grey.shade100),
                ),
              ),
              SizedBox(height: 14.h),
            ],
            Row(children: [
              if (item.isVegetarian) ...[
                Container(
                  width: 14.w,
                  height: 14.h,
                  padding: EdgeInsets.all(1.5.r),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.green, width: 1.2),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                        color: Colors.green, shape: BoxShape.circle),
                  ),
                ),
                SizedBox(width: 6.w),
              ],
              if (item.isSpicy) ...[
                Icon(Icons.local_fire_department_rounded,
                    size: 15.sp, color: Colors.red.shade400),
                SizedBox(width: 4.w),
              ],
              Expanded(
                child: Text(item.name,
                    style: TextStyle(
                        fontSize: 19.sp,
                        fontWeight: FontWeight.w800,
                        color: _dark)),
              ),
            ]),
            if (item.description != null) ...[
              SizedBox(height: 6.h),
              Text(item.description!,
                  style: TextStyle(fontSize: 13.sp, color: _grey, height: 1.4)),
            ],
            SizedBox(height: 10.h),
            Row(children: [
              Text(item.priceDisplay,
                  style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w800,
                      color: _dark)),
              if (item.hasDiscount) ...[
                SizedBox(width: 8.w),
                Text('Rs ${fmtMoney(item.compareAtPriceValue!)}',
                    style: TextStyle(
                        fontSize: 13.sp,
                        color: _grey,
                        decoration: TextDecoration.lineThrough)),
              ],
            ]),
            if (item.allergens.isNotEmpty) ...[
              SizedBox(height: 6.h),
              Text('Contains: ${item.allergens.join(', ')}',
                  style: TextStyle(
                      fontSize: 11.sp,
                      color: _grey,
                      fontStyle: FontStyle.italic)),
            ],
            if (item.hasSizes) _buildSizes(item.variants),
            ...item.optionGroups.map(_buildOptionGroup),
            SizedBox(height: 18.h),
            Text('Special instructions',
                style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: _dark)),
            SizedBox(height: 8.h),
            TextField(
              controller: noteController,
              maxLines: 2,
              maxLength: 200,
              style: TextStyle(fontSize: 13.sp),
              decoration: InputDecoration(
                hintText: 'e.g. no onions, extra spicy...',
                hintStyle: TextStyle(fontSize: 12.sp, color: _grey),
                filled: true,
                fillColor: const Color(0xFFF5F5F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.all(12.r),
              ),
            ),
            SizedBox(height: 20.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Quantity',
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: _dark)),
                Row(children: [
                  _stepperBtn(Icons.remove, () {
                    if (quantity > 1) setState(() => quantity--);
                  }),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Text('$quantity',
                        style: TextStyle(
                            fontSize: 16.sp, fontWeight: FontWeight.w700)),
                  ),
                  _stepperBtn(Icons.add, () => setState(() => quantity++)),
                ]),
              ],
            ),
            if (!_isValid) ...[
              SizedBox(height: 10.h),
              Text('Please complete the required options above.',
                  style: TextStyle(
                      fontSize: 11.5.sp,
                      color: Colors.red.shade400,
                      fontWeight: FontWeight.w600)),
            ],
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              height: 52.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  disabledBackgroundColor: _orange.withValues(alpha: 0.4),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r)),
                ),
                onPressed: !_isValid
                    ? null
                    : () async {
                        await widget.controller.addToCart(
                          item,
                          quantity: quantity,
                          note: noteController.text.trim().isEmpty
                              ? null
                              : noteController.text.trim(),
                          variant: _size,
                          selections: _buildSelections(),
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                child: Text(
                  'Add ${quantity > 1 ? '$quantity items' : 'item'} · Rs ${fmtMoney((_unitPrice * quantity))}',
                  style:
                      TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSizes(List<MenuVariantModel> sizes) {
    return Padding(
      padding: EdgeInsets.only(top: 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 1, color: Colors.grey.shade100),
          SizedBox(height: 14.h),
          Text('Choose a size',
              style: TextStyle(
                  fontSize: 14.sp, fontWeight: FontWeight.w700, color: _dark)),
          SizedBox(height: 8.h),
          for (final s in sizes)
            InkWell(
              onTap: s.isAvailable ? () => setState(() => _size = s) : null,
              child: Opacity(
                opacity: s.isAvailable ? 1 : 0.45,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Row(children: [
                    Icon(
                      _size?.id == s.id
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 20.sp,
                      color: _size?.id == s.id ? _orange : Colors.grey.shade400,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                          s.isAvailable
                              ? s.name
                              : '${s.name} (${s.availabilityNote ?? 'Sold out'})',
                          style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: _dark)),
                    ),
                    Text('Rs ${fmtMoney(s.price)}',
                        style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: _dark)),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOptionGroup(MenuOptionGroupModel g) {
    return Padding(
      padding: EdgeInsets.only(top: 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 1, color: Colors.grey.shade100),
          SizedBox(height: 14.h),
          Row(children: [
            Expanded(
              child: Text(g.name,
                  style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: _dark)),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: g.isRequired
                    ? _orange.withValues(alpha: 0.12)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Text(g.isRequired ? 'Required' : 'Optional',
                  style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: g.isRequired ? _orange : _grey)),
            ),
          ]),
          if (g.description != null && g.description!.isNotEmpty) ...[
            SizedBox(height: 3.h),
            Text(g.description!,
                style: TextStyle(fontSize: 12.sp, color: _grey)),
          ],
          SizedBox(height: 3.h),
          Text(
              g.rule ??
                  (g.effectiveMinSelect == g.maxSelect
                      ? 'Choose ${g.effectiveMinSelect}'
                      : 'Choose ${g.effectiveMinSelect}-${g.maxSelect}'),
              style: TextStyle(fontSize: 11.sp, color: _grey)),
          SizedBox(height: 8.h),
          ...List.generate(g.picks, (round) => _buildRound(g, round)),
        ],
      ),
    );
  }

  Widget _buildRound(MenuOptionGroupModel g, int round) {
    final selected = _selections[g.id]![round];
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (g.picks > 1) ...[
            SizedBox(height: 6.h),
            Text(g.roundLabel(round),
                style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: _dark)),
            SizedBox(height: 2.h),
          ],
          ...g.options
              .map((o) => _optionRow(g, round, o, selected.contains(o.id))),
        ],
      ),
    );
  }

  Widget _optionRow(
      MenuOptionGroupModel g, int round, MenuOptionModel o, bool selected) {
    return InkWell(
      onTap: () => _toggleOption(g, round, o),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Row(children: [
          Icon(
            g.isSingleChoice
                ? (selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off)
                : (selected ? Icons.check_box : Icons.check_box_outline_blank),
            size: 20.sp,
            color: selected ? _orange : Colors.grey.shade400,
          ),
          SizedBox(width: 10.w),
          if (o.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: CachedNetworkImage(
                imageUrl: o.imageUrl!,
                width: 44.w,
                height: 44.h,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                    width: 44.w, height: 44.h, color: Colors.grey.shade100),
                errorWidget: (_, __, ___) => Container(
                  width: 44.w,
                  height: 44.h,
                  color: Colors.grey.shade100,
                  child: Icon(Icons.restaurant_menu,
                      color: Colors.grey.shade300, size: 18.sp),
                ),
              ),
            ),
            SizedBox(width: 10.w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(o.name,
                      style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: _dark)),
                  if (o.isPopular) ...[
                    SizedBox(width: 6.w),
                    Text('Popular',
                        style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: _orange)),
                  ],
                ]),
                if (o.description != null && o.description!.isNotEmpty)
                  Text(o.description!,
                      style: TextStyle(fontSize: 11.sp, color: _grey)),
              ],
            ),
          ),
          if (o.priceDelta != 0)
            Text('Rs ${fmtMoney(o.priceDeltaValue)}',
                style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: _dark)),
        ]),
      ),
    );
  }

  Widget _stepperBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30.w,
        height: 30.h,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _orange),
        ),
        child: Icon(icon, size: 16.sp, color: _orange),
      ),
    );
  }
}
