import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Hungeri wordmark (assets/icons/hungeri_logo.svg, 648 × 240).
/// Dark purple on transparent — made for light backgrounds.
class HungeriLogo extends StatelessWidget {
  static const String asset = 'assets/icons/hungeri_logo.svg';

  /// Width / height of the artwork.
  static const double aspectRatio = 648.2 / 240.0;

  final double height;

  const HungeriLogo({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      height: height,
      width: height * aspectRatio,
      fit: BoxFit.contain,
      semanticsLabel: 'Hungeri',
    );
  }
}
