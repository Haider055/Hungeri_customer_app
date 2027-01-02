import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../Repositories/OrderRepository.dart';
import '../models/OrderModel.dart';
import '../models/ReviewModel.dart';
import '../services/ApiService.dart';
import '../utils/app_colors.dart';
import '../widgets/auth_widgets.dart';

/// Reports a problem with an order, and shows what was reported before with
/// Hungeri's answer.
class OrderIssuesScreen extends StatefulWidget {
  const OrderIssuesScreen({super.key, required this.order});
  final OrderModel order;

  @override
  State<OrderIssuesScreen> createState() => _OrderIssuesScreenState();
}

class _OrderIssuesScreenState extends State<OrderIssuesScreen> {
  final _repo = OrderRepository();
  final _message = TextEditingController();
  final _sending = false.obs;
  final _error = ''.obs;
  List<OrderIssue> _issues = const [];
  String? _type;
  late bool _canReport = widget.order.canReportIssue;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final issues = await _repo.getIssues(widget.order.id);
      if (mounted) setState(() => _issues = issues);
    } on ApiException catch (e) {
      _error.value = e.message;
    }
  }

  Future<void> _send() async {
    if (_sending.value) return;
    final message = _message.text.trim();
    if (_type == null) {
      _error.value = 'Choose what went wrong.';
      return;
    }
    if (message.length < 10) {
      _error.value = 'Tell us a little more, at least 10 characters.';
      return;
    }
    _sending.value = true;
    _error.value = '';
    try {
      await _repo.reportIssue(widget.order.id, type: _type!, message: message);
      if (!mounted) return;
      _message.clear();
      setState(() => _type = null);
      Get.snackbar('Report sent', 'We will look into it and let you know.',
          snackPosition: SnackPosition.BOTTOM);
      await _load();
    } on ApiException catch (e) {
      _error.value = e.message;
      // Too late, or too many reports: no point in leaving the form open.
      if (e.fieldError('order') != null && mounted) {
        setState(() => _canReport = false);
      }
    } finally {
      _sending.value = false;
    }
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Problem with order #${widget.order.orderNumber}',
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: EdgeInsets.all(20.r),
        children: [
          for (final i in _issues) _issue(i),
          if (_canReport) ...[
            Text('What went wrong?',
                style:
                    TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              children: [
                for (final t in OrderIssue.types.entries)
                  ChoiceChip(
                    label: Text(t.value),
                    selected: _type == t.key,
                    selectedColor: AppColors.primary.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _type = t.key),
                  ),
              ],
            ),
            SizedBox(height: 14.h),
            TextField(
              controller: _message,
              maxLength: 1000,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: 13.sp),
              decoration: InputDecoration(
                  hintText: 'Tell us what happened',
                  hintStyle: TextStyle(
                      fontSize: 13.sp, color: Colors.grey.shade500)),
            ),
            SizedBox(height: 14.h),
          ],
          AuthErrorBanner(_error),
          if (_canReport)
            AuthPrimaryButton(
                label: 'Send report', loading: _sending, onPressed: _send),
        ],
      ),
    );
  }

  Widget _issue(OrderIssue i) => Container(
        margin: EdgeInsets.only(bottom: 14.h),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(i.typeLabel,
                      style: TextStyle(
                          fontSize: 13.sp, fontWeight: FontWeight.w700)),
                ),
                Text(i.isResolved ? 'Answered' : 'We are looking into it',
                    style: TextStyle(
                        fontSize: 11.5.sp,
                        color:
                            i.isResolved ? AppColors.success : Colors.grey)),
              ],
            ),
            SizedBox(height: 4.h),
            Text(i.message, style: TextStyle(fontSize: 13.sp)),
            if (i.resolution?.isNotEmpty ?? false) ...[
              SizedBox(height: 8.h),
              Text('Hungeri: ${i.resolution}',
                  style:
                      TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      );
}
