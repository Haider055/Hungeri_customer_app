import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../Repositories/FavouriteRepository.dart';
import '../models/RestaurantModel.dart';
import '../services/ApiService.dart';
import '../services/address_book.dart';
import '../services/favourites_service.dart';
import '../services/session_service.dart';
import '../widgets/restaurant_card.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  List<RestaurantModel>? _list;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!SessionService.to.isLoggedIn.value) return;
    setState(() => _error = '');
    try {
      final place = AddressBook.to.current.value;
      final list = await FavouriteRepository()
          .list(lat: place?.latitude, lng: place?.longitude);
      if (mounted) setState(() => _list = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _signIn() async {
    if (await SessionService.to.ensureSignedIn()) await _load();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Favourites',
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        if (!SessionService.to.isLoggedIn.value) {
          return _message('Sign in to see your favourites', 'Sign in', _signIn);
        }
        if (_error.isNotEmpty) return _message(_error, 'Try again', _load);
        final all = _list;
        if (all == null) {
          return const Center(child: CircularProgressIndicator());
        }
        // One un-hearted here or on its own page leaves the list.
        final list = all.where(FavouritesService.to.isFavourite).toList();
        if (list.isEmpty) {
          return _message('Tap the heart on a restaurant to keep it here.');
        }
        return RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: EdgeInsets.only(top: 12.h),
            children: [for (final r in list) RestaurantCard(restaurant: r)],
          ),
        );
      }),
    );
  }

  Widget _message(String text, [String? action, VoidCallback? onTap]) => Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite_border_rounded,
                  size: 52.sp, color: Colors.grey.shade300),
              SizedBox(height: 12.h),
              Text(text, textAlign: TextAlign.center),
              if (action != null)
                TextButton(onPressed: onTap, child: Text(action)),
            ],
          ),
        ),
      );
}
