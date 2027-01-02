import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/RestaurantModel.dart';
import '../services/favourites_service.dart';

class FavouriteButton extends StatelessWidget {
  const FavouriteButton(this.restaurant, {super.key});
  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) => Obx(() {
        final on = FavouritesService.to.isFavourite(restaurant);
        return IconButton.filled(
          tooltip: on ? 'Remove from favourites' : 'Add to favourites',
          onPressed: () => FavouritesService.to.toggle(restaurant),
          style: IconButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0.35)),
          icon: Icon(
              on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: on ? Colors.redAccent : Colors.white,
              size: 20),
        );
      });
}
