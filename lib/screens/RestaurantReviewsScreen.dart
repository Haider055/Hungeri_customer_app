import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../Repositories/RestaurantRepository.dart';
import '../models/RestaurantModel.dart';
import '../models/ReviewModel.dart';
import '../services/ApiService.dart';
import '../utils/app_colors.dart';
import '../widgets/stars.dart';

/// What customers said about a restaurant.
class RestaurantReviewsScreen extends StatefulWidget {
  const RestaurantReviewsScreen({super.key, required this.restaurant});
  final RestaurantModel restaurant;

  @override
  State<RestaurantReviewsScreen> createState() =>
      _RestaurantReviewsScreenState();
}

class _RestaurantReviewsScreenState extends State<RestaurantReviewsScreen> {
  final _repo = RestaurantRepository();
  final List<ReviewModel> _reviews = [];
  ReviewSummary _summary = const ReviewSummary();
  int? _stars;
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String _error = '';

  /// Bumped when the filter changes, so an older answer is dropped.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = _request;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final p = await _repo.getReviews(widget.restaurant.id,
          page: _page + 1, rating: _stars);
      if (!mounted || request != _request) return;
      setState(() {
        _page++;
        final seen = _reviews.map((r) => r.id).toSet();
        _reviews.addAll(p.items.where((r) => seen.add(r.id)));
        _summary = p.summary;
        _hasMore = p.hasMore;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _filter(int? stars) {
    _request++;
    _stars = stars;
    _page = 0;
    _reviews.clear();
    _hasMore = true;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(widget.restaurant.name,
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: EdgeInsets.all(20.r),
        children: [
          if (_summary.average != null) ...[
            Row(
              children: [
                Text(_summary.average!.toStringAsFixed(1),
                    style: TextStyle(
                        fontSize: 30.sp, fontWeight: FontWeight.w800)),
                SizedBox(width: 10.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stars(_summary.average!.round()),
                    Text(
                        _summary.count == 1
                            ? '1 review'
                            : '${_summary.count} reviews',
                        style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 8.w,
              children: [
                _chip('All', null),
                for (var s = 5; s >= 1; s--)
                  if ((_summary.stars[s] ?? 0) > 0)
                    _chip('$s ${s == 1 ? 'star' : 'stars'} (${_summary.stars[s]})', s),
              ],
            ),
            SizedBox(height: 12.h),
          ],
          for (final r in _reviews) _review(r),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error.isNotEmpty) ...[
            Text(_error, textAlign: TextAlign.center),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ] else if (_reviews.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 60.h),
              child: const Text('No reviews yet', textAlign: TextAlign.center),
            )
          else if (_hasMore)
            TextButton(onPressed: _load, child: const Text('Show more')),
        ],
      ),
    );
  }

  Widget _chip(String label, int? stars) => ChoiceChip(
        label: Text(label),
        selected: _stars == stars,
        selectedColor: AppColors.primary.withValues(alpha: 0.2),
        onSelected: (_) => _filter(stars),
      );

  Widget _review(ReviewModel r) => Padding(
        padding: EdgeInsets.only(bottom: 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(r.author,
                      style: TextStyle(
                          fontSize: 13.5.sp, fontWeight: FontWeight.w700)),
                ),
                Text(DateFormat('d MMM y').format(r.createdAt),
                    style: TextStyle(fontSize: 11.sp, color: Colors.grey)),
              ],
            ),
            SizedBox(height: 3.h),
            ReviewBody(r),
          ],
        ),
      );
}

/// Stars, words, photos and the restaurant's answer.
class ReviewBody extends StatelessWidget {
  const ReviewBody(this.review, {super.key});
  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    final liked = [
      for (final d in review.dishes)
        if (d.liked && d.name.isNotEmpty) d.name
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stars(review.rating),
        if (review.comment.isNotEmpty) ...[
          SizedBox(height: 6.h),
          Text(review.comment, style: TextStyle(fontSize: 13.sp, height: 1.4)),
        ],
        if (liked.isNotEmpty) ...[
          SizedBox(height: 6.h),
          Text('Liked: ${liked.join(', ')}',
              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        ],
        if (review.photos.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            children: [
              for (final p in review.photos)
                GestureDetector(
                  onTap: () => Get.dialog(GestureDetector(
                    onTap: () => Get.back(),
                    child: InteractiveViewer(
                        child: CachedNetworkImage(imageUrl: p.url)),
                  )),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10.r),
                    child: CachedNetworkImage(
                        imageUrl: p.url,
                        width: 90.w,
                        height: 90.w,
                        fit: BoxFit.cover),
                  ),
                ),
            ],
          ),
        ],
        if (review.reply?.isNotEmpty ?? false) ...[
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(10.r),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text('Restaurant: ${review.reply}',
                style: TextStyle(fontSize: 12.5.sp, height: 1.4)),
          ),
        ],
      ],
    );
  }
}
