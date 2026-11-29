import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/CartController.dart';

/// Why the cart can't be ordered right now (closed, out of range, below the
/// minimum …), in the server's own words from POST /orders/quote — or why
/// the price couldn't be refreshed. Shows nothing when all is well.
class QuoteNotice extends StatelessWidget {
  const QuoteNotice({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return Obx(() {
      final reason = cart.canPlace ? null : cart.cannotPlaceReason;
      final error = cart.quoteError.value;
      final text = reason ??
          (!cart.canPlace
              ? 'This order can\'t be placed right now.'
              : error.isNotEmpty
                  ? error
                  : null);
      if (text == null) return const SizedBox.shrink();
      final blocking = !cart.canPlace;
      final retry = !blocking && error.isNotEmpty;
      final color = blocking ? Colors.red.shade700 : Colors.orange.shade800;
      return Padding(
        padding: padding,
        child: GestureDetector(
          // A failed price check can be retried; the cart shows no price
          // until the server has priced it.
          onTap: retry ? cart.refreshQuote : null,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(blocking ? Icons.block_rounded : Icons.wifi_off_rounded,
                    color: color, size: 18.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(retry ? '$text Tap to retry.' : text,
                      style: TextStyle(
                          fontSize: 12.5.sp, color: color, height: 1.35)),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
