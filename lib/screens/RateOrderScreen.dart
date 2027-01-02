import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../Repositories/OrderRepository.dart';
import '../models/OrderModel.dart';
import '../models/ReviewModel.dart';
import '../services/ApiService.dart';
import '../services/photo_picker.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/stars.dart';

/// Rates a delivered order, or changes that review. Closes with true once
/// something was saved.
class RateOrderScreen extends StatefulWidget {
  const RateOrderScreen({super.key, required this.order});
  final OrderModel order;

  @override
  State<RateOrderScreen> createState() => _RateOrderScreenState();
}

class _RateOrderScreenState extends State<RateOrderScreen> {
  final _repo = OrderRepository();
  late final ReviewModel? _before = widget.order.review;
  late bool _isNew = _before == null;

  late int _rating = _before?.rating ?? 0;
  late bool? _riderLiked = _before?.riderLiked;
  late final Map<String, bool> _dishes = {
    for (final d in _before?.dishes ?? const <ReviewDish>[]) d.itemId: d.liked
  };
  late final _comment = TextEditingController(text: _before?.comment);

  /// The photo already on the review, and the one picked now.
  late ReviewPhoto? _oldPhoto = _before?.photos.firstOrNull;
  ReviewPhoto? _removed;
  String? _newPhoto;

  final _saving = false.obs;
  final _error = ''.obs;
  bool _saved = false;

  Future<void> _save() async {
    if (_saving.value) return;
    if (_rating == 0) {
      _error.value = 'Tap the stars to rate your order.';
      return;
    }
    _saving.value = true;
    _error.value = '';
    try {
      final comment = _comment.text.trim();
      await _repo.saveReview(
        widget.order.id,
        {
          'rating': _rating,
          'comment': comment.isEmpty ? null : comment,
          if (!widget.order.isPickup) 'rider_liked': _riderLiked,
          'items': [
            for (final e in _dishes.entries) {'item': e.key, 'liked': e.value}
          ],
        },
        isNew: _isNew,
      );
      // From here on a second try changes the review instead of adding one.
      _isNew = false;
      _saved = true;
      if (_removed != null) {
        await _repo.deleteReviewPhoto(widget.order.id, _removed!.id);
        _removed = null;
      }
      if (_newPhoto != null) {
        await _repo.addReviewPhoto(widget.order.id, _newPhoto!);
        _newPhoto = null;
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
      Get.snackbar('Thank you', 'Your review is saved.',
          snackPosition: SnackPosition.BOTTOM);
    } on ApiException catch (e) {
      _error.value = _saved
          ? 'Your review is saved, but the photo is not: ${e.message}'
          : e.message;
    } finally {
      _saving.value = false;
    }
  }

  Future<void> _pickPhoto() async {
    final path = await pickPhoto();
    if (path != null && mounted) setState(() => _newPhoto = path);
  }

  void _dropPhoto() => setState(() {
        _removed ??= _oldPhoto;
        _oldPhoto = null;
        _newPhoto = null;
      });

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final heading = TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700);
    final hasPhoto = _newPhoto != null || _oldPhoto != null;
    return PopScope(
      canPop: !_saved,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) Navigator.of(context).pop(true);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Text(_before == null ? 'Rate your order' : 'Edit your review',
              style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700)),
        ),
        body: ListView(
          padding: EdgeInsets.all(20.r),
          children: [
            Text('How was ${order.restaurantName}?', style: heading),
            Stars(_rating,
                size: 34.sp, onChanged: (v) => setState(() => _rating = v)),
            SizedBox(height: 16.h),
            if (!order.isPickup)
              Thumbs(
                label: 'Your rider',
                value: _riderLiked,
                onChanged: (v) => setState(() => _riderLiked = v),
              ),
            for (final item in order.items.where((i) => i.id.isNotEmpty))
              Thumbs(
                label: [item.name, if (item.variant != null) item.variant!]
                    .join(', '),
                value: _dishes[item.id],
                onChanged: (v) => setState(() => v == null
                    ? _dishes.remove(item.id)
                    : _dishes[item.id] = v),
              ),
            SizedBox(height: 16.h),
            TextField(
              controller: _comment,
              maxLength: 1000,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: 13.sp),
              decoration: InputDecoration(
                  hintText: 'Tell others about it (optional)',
                  hintStyle: TextStyle(
                      fontSize: 13.sp, color: Colors.grey.shade500)),
            ),
            SizedBox(height: 12.h),
            if (hasPhoto)
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10.r),
                    child: SizedBox(
                      width: 84.w,
                      height: 84.w,
                      child: _newPhoto != null
                          ? Image.file(File(_newPhoto!), fit: BoxFit.cover)
                          : CachedNetworkImage(
                              imageUrl: _oldPhoto!.url, fit: BoxFit.cover),
                    ),
                  ),
                  TextButton(
                      onPressed: _dropPhoto, child: const Text('Remove photo')),
                ],
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Add a photo'),
                ),
              ),
            SizedBox(height: 16.h),
            AuthErrorBanner(_error),
            AuthPrimaryButton(
                label: 'Save review', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
