import 'package:flutter/material.dart';

/// Includes the overlapping avatar and actions inside the hit-test bounds.
class PublicProfileHeader extends StatelessWidget {
  const PublicProfileHeader({
    super.key,
    required this.banner,
    required this.avatar,
    required this.actions,
  });

  final Widget banner;
  final Widget avatar;
  final Widget actions;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 258),
    child: Stack(
      children: [
        Positioned(top: 0, left: 0, right: 0, height: 200, child: banner),
        Positioned(top: 152, left: 16, width: 96, height: 96, child: avatar),
        Padding(
          padding: const EdgeInsets.fromLTRB(128, 211, 16, 13),
          child: Align(alignment: Alignment.centerRight, child: actions),
        ),
      ],
    ),
  );
}
