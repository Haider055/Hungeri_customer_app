import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// One to five stars. Tappable when [onChanged] is given.
class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16, this.onChanged});
  final int value;
  final double size;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            if (onChanged == null)
              _star(i)
            else
              IconButton(
                tooltip: '$i out of 5',
                onPressed: () => onChanged!(i),
                icon: _star(i),
              ),
        ],
      );

  Widget _star(int i) => Icon(
        i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
        size: size,
        color: i <= value ? AppColors.primary : Colors.grey.shade400,
      );
}

/// Thumb up or down; tapping the chosen one again takes it back.
class Thumbs extends StatelessWidget {
  const Thumbs(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged});
  final String label;
  final bool? value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label)),
          for (final up in const [true, false])
            IconButton(
              tooltip: up ? 'Liked $label' : 'Did not like $label',
              onPressed: () => onChanged(value == up ? null : up),
              icon: Icon(
                up
                    ? (value == true
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined)
                    : (value == false
                        ? Icons.thumb_down_rounded
                        : Icons.thumb_down_outlined),
                color: value == up ? AppColors.primary : Colors.grey.shade500,
              ),
            ),
        ],
      );
}
