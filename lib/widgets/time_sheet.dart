import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../Repositories/RestaurantRepository.dart';
import '../services/ApiService.dart';
import '../utils/app_colors.dart';
import '../utils/schedule.dart';

/// What was picked: a slot, or null for as soon as possible.
class TimeChoice {
  final String? slot;
  const TimeChoice(this.slot);
}

/// Asks when the order should arrive or be ready. Null if closed.
Future<TimeChoice?> showTimeSheet({
  required String restaurantId,
  required String type,
  double? lat,
  double? lng,
  String? selected,
}) =>
    Get.bottomSheet<TimeChoice>(
      _TimeSheet(
        days: RestaurantRepository()
            .getSlots(restaurantId, type: type, lat: lat, lng: lng),
        selected: selected,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    );

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.days, this.selected});
  final Future<List<List<String>>> days;
  final String? selected;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  int? _day;

  void _choose(String? slot) => Navigator.of(context).pop(TimeChoice(slot));

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: 460.h,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 4.h),
              child: Text('When would you like it?',
                  style:
                      TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(Icons.bolt_rounded),
              title: const Text('As soon as possible'),
              trailing: widget.selected == null
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () => _choose(null),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder(
                future: widget.days,
                builder: (context, snap) {
                  if (snap.hasError) {
                    final e = snap.error;
                    return _note(e is ApiException
                        ? e.message
                        : 'Could not load the times. Please try again.');
                  }
                  final days = snap.data;
                  if (days == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (days.isEmpty) {
                    return _note('This restaurant has no times to order ahead '
                        'for right now.');
                  }
                  return _slots(days);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _note(String text) => Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Text(text, textAlign: TextAlign.center),
        ),
      );

  Widget _slots(List<List<String>> days) {
    final picked = days.indexWhere((d) => d.contains(widget.selected));
    final day = _day ?? (picked < 0 ? 0 : picked);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            children: [
              for (final (i, d) in days.indexed)
                Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: ChoiceChip(
                    label: Text(slotDay(slotClock(d.first))),
                    selected: i == day,
                    selectedColor: AppColors.primary.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _day = i),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: ValueKey(day),
            children: [
              for (final slot in days[day])
                ListTile(
                  dense: true,
                  title: Text(DateFormat('h:mm a').format(slotClock(slot))),
                  trailing: slot == widget.selected
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () => _choose(slot),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
