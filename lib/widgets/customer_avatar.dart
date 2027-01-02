import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// The customer's photo, or a person icon.
class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({super.key, this.url, required this.size});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(Icons.person, color: AppColors.primary, size: size / 2);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: url == null || url!.isEmpty
          ? icon
          : CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => icon,
            ),
    );
  }
}
