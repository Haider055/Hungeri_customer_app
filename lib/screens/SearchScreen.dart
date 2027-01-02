import '../utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/RestaurantSearchController.dart';
import '../widgets/restaurant_card.dart';

const Color _yellow = AppColors.primary;
const Color _dark = Color(0xFF1A1A1A);
const Color _grey = Color(0xFF8A8A8A);
const Color _bgGrey = Color(0xFFF5F5F5);

/// Search restaurants, cuisines and dishes (GET /restaurants?q=). The
/// Search tab of the main screen; the home search bar opens it too, with
/// the cursor in the field (see MainController.changeTab).
class SearchScreen extends GetView<RestaurantSearchController> {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _SearchHeader(controller: controller),
            Obx(() =>
                controller.isLoading.value && controller.results.isNotEmpty
                    ? const LinearProgressIndicator(
                        minHeight: 2, color: _yellow, backgroundColor: _bgGrey)
                    : const SizedBox(height: 2)),
            Obx(() => controller.notDelivering.value
                ? Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 6.h),
                    child: Text(
                        'These don\'t deliver to your address, but you can '
                        'collect your order.',
                        style: TextStyle(fontSize: 12.5.sp, color: _grey)),
                  )
                : const SizedBox.shrink()),
            Expanded(child: Obx(_body)),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final c = controller;
    final q = c.query.value;

    if (q.length < RestaurantSearchController.minLength) {
      return _IdleView(controller: c);
    }
    if (c.error.value.isNotEmpty && c.results.isEmpty) {
      return _Message(
        icon: Icons.wifi_off_rounded,
        title: c.error.value,
        action: TextButton(
          onPressed: c.retry,
          child: const Text('Try again',
              style: TextStyle(color: _yellow, fontWeight: FontWeight.w700)),
        ),
      );
    }
    if (c.results.isEmpty) {
      // Still typing / first answer on its way.
      if (c.isLoading.value || c.searchedFor.value != q) {
        return const Center(
            child: CircularProgressIndicator(color: _yellow, strokeWidth: 2.5));
      }
      return _Message(
        icon: Icons.search_off_rounded,
        title: 'No results for “$q”',
        body: 'Try a restaurant name, a cuisine like “biryani”, '
            'or a dish like “pizza”.',
      );
    }

    // Read here so this Obx tracks them; item builders run lazily, outside it.
    final items = c.results.toList();
    final loadingMore = c.isLoadingMore.value;
    return ListView.builder(
      controller: c.scrollCtrl,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(top: 8.h, bottom: 24.h),
      itemCount: items.length + 1,
      itemBuilder: (_, i) {
        if (i == items.length) {
          return loadingMore
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  child: const Center(
                      child: CircularProgressIndicator(
                          color: _yellow, strokeWidth: 2.5)),
                )
              : const SizedBox.shrink();
        }
        // Same card as the home screen's restaurant list.
        return RestaurantCard(
          restaurant: items[i],
          onTap: () => c.openRestaurant(items[i]),
        );
      },
    );
  }
}

// ── Header: back + search field ─────────────────────────────────────────────
class _SearchHeader extends StatelessWidget {
  final RestaurantSearchController controller;
  const _SearchHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48.h,
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              decoration: BoxDecoration(
                color: _bgGrey,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: _yellow, size: 21.sp),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: TextField(
                      controller: controller.textCtrl,
                      focusNode: controller.focusNode,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => controller.submit(),
                      style: TextStyle(fontSize: 14.sp, color: _dark),
                      decoration: InputDecoration(
                        hintText: 'Restaurants, cuisines or dishes',
                        hintStyle: TextStyle(fontSize: 14.sp, color: _grey),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  Obx(() => controller.query.value.isEmpty
                      ? const SizedBox.shrink()
                      : GestureDetector(
                          onTap: controller.clear,
                          child: Padding(
                            padding: EdgeInsets.all(4.r),
                            child: Icon(Icons.cancel_rounded,
                                color: Colors.grey.shade400, size: 18.sp),
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Before typing: recent searches + cuisines ───────────────────────────────
class _IdleView extends StatelessWidget {
  final RestaurantSearchController controller;
  const _IdleView({required this.controller});

  @override
  Widget build(BuildContext context) => Obx(_build);

  Widget _build() {
    final recent = controller.recent.toList();
    final cuisines = controller.cuisines;
    if (recent.isEmpty && cuisines.isEmpty) {
      return const _Message(
        icon: Icons.search_rounded,
        title: 'What are you craving?',
        body: 'Search for a restaurant, a cuisine or a dish.',
      );
    }
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: _sectionTitle('Recent searches')),
              GestureDetector(
                onTap: controller.clearRecent,
                child: Text('Clear',
                    style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: _yellow)),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          for (final r in recent)
            InkWell(
              onTap: () => controller.searchFor(r),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10.h),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, color: _grey, size: 20.sp),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(r,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14.sp, color: _dark)),
                    ),
                    GestureDetector(
                      onTap: () => controller.removeRecent(r),
                      child: Icon(Icons.close_rounded,
                          color: Colors.grey.shade400, size: 18.sp),
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(height: 18.h),
        ],
        if (cuisines.isNotEmpty) ...[
          _sectionTitle('Cuisines'),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final name in cuisines)
                ActionChip(
                  label: Text(name),
                  onPressed: () => controller.searchFor(name),
                  backgroundColor: _bgGrey,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: _dark),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _sectionTitle(String t) => Text(t,
      style: TextStyle(
          fontSize: 15.sp, fontWeight: FontWeight.w800, color: _dark));
}

// ── Centered icon + message ─────────────────────────────────────────────────
class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  const _Message({
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration:
                  const BoxDecoration(color: _bgGrey, shape: BoxShape.circle),
              child: Icon(icon, size: 32.sp, color: _grey),
            ),
            SizedBox(height: 16.h),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: _dark)),
            if (body != null) ...[
              SizedBox(height: 6.h),
              Text(body!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.sp, color: _grey, height: 1.4)),
            ],
            if (action != null) ...[SizedBox(height: 8.h), action!],
          ],
        ),
      ),
    );
  }
}
