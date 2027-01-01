import '../utils/app_colors.dart';
import '../utils/format.dart';
import '../utils/schedule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/CheckoutController.dart';
import '../models/OrderTotals.dart';
import '../services/active_orders_service.dart';
import '../widgets/quote_notice.dart';

class CheckoutScreen extends GetView<CheckoutController> {
  const CheckoutScreen({super.key});

  static const Color _orange = AppColors.primary;
  static const Color _dark = Color(0xFF1A1A1A);
  static const Color _grey = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _dark, size: 20.sp),
          onPressed: Get.back,
        ),
        title: Text('Checkout',
            style: TextStyle(
                color: _dark, fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: EdgeInsets.all(16.r),
        children: [
          Obx(() => controller.activeOrders.canPlaceOrder
              ? const SizedBox.shrink()
              : Padding(
                  padding: EdgeInsets.only(bottom: 14.h),
                  child: const OrderLimitNotice(),
                )),
          const QuoteNotice(padding: EdgeInsets.only(bottom: 14)),
          Obx(() => SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                        value: 'delivery',
                        label: Text('Delivery'),
                        icon: Icon(Icons.delivery_dining_outlined)),
                    ButtonSegment(
                        value: 'pickup',
                        label: Text('Pickup'),
                        icon: Icon(Icons.storefront_outlined)),
                  ],
                  selected: {controller.cart.orderType.value},
                  onSelectionChanged: (v) => controller.cart.setType(v.first),
                ),
              )),
          SizedBox(height: 14.h),
          Obx(() => controller.cart.isPickup
              ? _sectionCard(
                  title: 'Collect from',
                  icon: Icons.storefront_outlined,
                  child: Text(
                      [
                        controller.cart.restaurant.value?.name,
                        controller.cart.restaurant.value?.addressLine,
                        controller.cart.restaurant.value?.city,
                      ].where((p) => p != null && p.isNotEmpty).join(', '),
                      style: TextStyle(fontSize: 14.sp, color: _dark)),
                )
              : _sectionCard(
            title: 'Delivery address',
            icon: Icons.location_on_outlined,
            trailing: GestureDetector(
              onTap: controller.changeAddress,
              child: Text('Change',
                  style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: _orange)),
            ),
            child: Obx(() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        controller.hasAddress
                            ? controller.place!.oneLine
                            : 'Add a delivery address',
                        style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: controller.hasAddress ? _dark : _orange)),
                    if (controller.place?.instructions.isNotEmpty ??
                        false) ...[
                      SizedBox(height: 3.h),
                      Text('Rider: ${controller.place!.instructions}',
                          style: TextStyle(fontSize: 12.sp, color: _grey)),
                    ],
                  ],
                )),
          )),
          SizedBox(height: 14.h),
          _sectionCard(
            title: 'Time',
            icon: Icons.schedule_rounded,
            trailing: GestureDetector(
              onTap: controller.changeTime,
              child: Text('Change',
                  style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: _orange)),
            ),
            child: Obx(() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        switch (controller.cart.scheduledFor.value) {
                          null => 'As soon as possible',
                          final slot => slotLabel(slot),
                        },
                        style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: _dark)),
                    if (controller.cart.scheduleError.value.isNotEmpty)
                      Text(controller.cart.scheduleError.value,
                          style: TextStyle(
                              fontSize: 12.sp, color: Colors.red.shade700)),
                  ],
                )),
          ),
          SizedBox(height: 14.h),

          _sectionCard(
            title: 'Payment method',
            icon: Icons.payments_outlined,
            child: Obx(() => Column(
                  children: [
                    _paymentOption(
                        'cod',
                        controller.cart.isPickup
                            ? 'Cash at the restaurant'
                            : 'Cash on delivery',
                        Icons.money_rounded),
                    Divider(height: 20.h, color: Colors.grey.shade100),
                    _paymentOption('card', 'Credit / Debit card',
                        Icons.credit_card_rounded,
                        enabled: false),
                  ],
                )),
          ),
          SizedBox(height: 14.h),

          _sectionCard(
            title: 'Promo code',
            icon: Icons.local_offer_outlined,
            child: Obx(_promo),
          ),
          SizedBox(height: 14.h),

          _sectionCard(
            title: 'Order summary',
            icon: Icons.receipt_long_outlined,
            child: Obx(() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...controller.cart.items.map((c) => Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${c.quantity}x ${c.item.name}',
                                        style: TextStyle(
                                            fontSize: 13.sp, color: _dark)),
                                    if (c.optionsSummary.isNotEmpty)
                                      Text(c.optionsSummary,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 11.sp, color: _grey)),
                                  ],
                                ),
                              ),
                              Text(
                                  'Rs ${fmtMoneyOr(controller.cart.lineTotalFor(c))}',
                                  style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: _dark)),
                            ],
                          ),
                        )),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      child: Divider(height: 1, color: Colors.grey.shade100),
                    ),
                    // The quote's rows as-is (POST /orders/quote) — the same
                    // code that prices the real order. No app maths.
                    if (controller.cart.totals == null)
                      Text(
                          controller.cart.quoteError.value.isNotEmpty
                              ? 'Price unavailable right now.'
                              : 'Calculating price…',
                          style: TextStyle(fontSize: 13.sp, color: _grey))
                    else
                      for (final (i, line)
                          in controller.cart.totals!.lines.indexed) ...[
                        if (i > 0) SizedBox(height: 6.h),
                        _billRow(line.label, line.amount),
                      ],
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      child: Divider(height: 1, color: Colors.grey.shade100),
                    ),
                    if (controller.cart.currentQuote?.promotionName
                        case final deal?)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: Text('Deal applied: $deal',
                            style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.success)),
                      ),
                    _billRow('Total', controller.cart.total, bold: true),
                  ],
                )),
          ),
          SizedBox(height: 14.h),

          _sectionCard(
            title: 'Special instructions',
            icon: Icons.edit_note_rounded,
            child: TextField(
              controller: controller.instructionsController,
              maxLines: 3,
              maxLength: 300,
              style: TextStyle(fontSize: 13.sp),
              decoration: InputDecoration(
                hintText: 'Add a note for the restaurant (optional)',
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
          ),
          SizedBox(height: 120.h),
        ],
      ),
      bottomSheet: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -4)),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52.h,
            child: Obx(() => ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    disabledBackgroundColor: _orange.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  // Disabled while placing, until the server has priced
                  // this exact cart, and when it says the order can't go
                  // through (reason shown above).
                  onPressed: controller.isPlacingOrder.value ||
                          controller.cart.total == null ||
                          !controller.cart.canPlace
                      ? null
                      : controller.placeOrder,
                  child: controller.isPlacingOrder.value
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : Text(
                          'Place order · Rs ${fmtMoneyOr(controller.cart.total)}',
                          style:
                              TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
                        ),
                )),
          ),
        ),
      ),
    );
  }

  /// The applied code with a way to remove it, or a field for one plus the
  /// restaurant's own codes to tap.
  Widget _promo() {
    final cart = controller.cart;
    final code = cart.promoCode.value;
    if (code.isNotEmpty) {
      return Row(children: [
        Icon(Icons.check_circle_rounded,
            color: AppColors.success, size: 18.sp),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(code,
              style: TextStyle(
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                  color: _dark)),
        ),
        TextButton(
            onPressed: cart.removePromo, child: const Text('Remove')),
      ]);
    }
    final codes = (cart.restaurant.value?.deals ?? const [])
        .where((d) => d.code != null)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: controller.promoController,
              maxLength: 40,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => controller.applyPromo(),
              style: TextStyle(fontSize: 13.sp),
              decoration: InputDecoration(
                hintText: 'Enter a code',
                hintStyle: TextStyle(fontSize: 12.sp, color: _grey),
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF5F5F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.all(12.r),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          TextButton(
              onPressed: controller.applyPromo, child: const Text('Apply')),
        ]),
        if (cart.promoError.value.isNotEmpty) ...[
          SizedBox(height: 6.h),
          Text(cart.promoError.value,
              style: TextStyle(fontSize: 12.sp, color: Colors.red.shade700)),
        ],
        if (codes.isNotEmpty) ...[
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            children: [
              for (final d in codes)
                ActionChip(
                  label: Text('${d.code} · ${d.badge}',
                      style: TextStyle(fontSize: 12.sp, color: _dark)),
                  onPressed: () => controller.applyPromo(d.code),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _paymentOption(String value, String label, IconData icon,
      {bool enabled = true}) {
    final selected = controller.paymentMethod.value == value;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: InkWell(
        onTap: enabled ? () => controller.setPaymentMethod(value) : null,
        child: Row(
          children: [
            Icon(icon, size: 20.sp, color: _dark),
            SizedBox(width: 12.w),
            Expanded(
              child: Row(children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w600,
                        color: _dark)),
                if (!enabled) ...[
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                    child: Text('Coming soon',
                        style: TextStyle(fontSize: 9.sp, color: _grey)),
                  ),
                ],
              ]),
            ),
            if (enabled)
              Container(
                width: 20.w,
                height: 20.h,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: selected ? _orange : Colors.grey.shade300, width: 2),
                  color: selected ? _orange : Colors.transparent,
                ),
                child: selected
                    ? const Icon(Icons.check, color: Colors.white, size: 12)
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _billRow(String label, double? amount, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: bold ? 15.sp : 13.sp,
                color: bold ? _dark : _grey,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        Text(amount == null ? 'Rs …' : fmtBillAmount(amount),
            style: TextStyle(
                fontSize: bold ? 15.sp : 13.sp,
                color: _dark,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(icon, size: 17.sp, color: _orange),
                SizedBox(width: 8.w),
                Text(title,
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: _dark)),
              ]),
              if (trailing != null) trailing,
            ],
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}
