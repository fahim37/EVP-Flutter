import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

// Placeholders for a profile with no photo / logo / cover, matching the web
// app (components/profile/profile-placeholders.tsx).

/// First letter of the first and last word across the given name parts:
/// "Malachi Adebayo" -> "MA", "Acme" -> "A", "Blue Sky Media" -> "BM".
String profileInitials(List<String?> parts) {
  final leadingJunk = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);
  final words = parts
      .whereType<String>()
      .join(' ')
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceFirst(leadingJunk, ''))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '';
  final first = String.fromCharCode(words.first.runes.first);
  final last = words.length > 1
      ? String.fromCharCode(words.last.runes.first)
      : '';
  return (first + last).toUpperCase();
}

/// Brand gradient with initials (or a person / building icon when there is
/// no name). Fills its parent; the parent controls size and rounding.
class ProfileAvatarFallback extends StatelessWidget {
  const ProfileAvatarFallback({
    super.key,
    required this.name,
    this.isCompany = false,
    this.fontSize = 30,
  });

  final List<String?> name;
  final bool isCompany;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final initials = profileInitials(name);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide.isFinite
            ? constraints.biggest.shortestSide
            : 96.0;
        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4A9BE6), Color(0xFF2B7FD0), Color(0xFF1B5A9E)],
            ),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                right: -side / 4,
                top: -side / 4,
                width: side * 0.75,
                height: side * 0.75,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.10),
                  ),
                ),
              ),
              Semantics(
                label: name.whereType<String>().join(' ').trim().isEmpty
                    ? 'Profile'
                    : name.whereType<String>().join(' ').trim(),
                child: initials.isNotEmpty
                    ? Text(
                        initials,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: fontSize,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      )
                    : Icon(
                        isCompany ? Icons.business : Icons.person_outline,
                        color: Colors.white.withOpacity(0.9),
                        size: side / 2,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Soft brand gradient with a dot grid and decorative shapes, shown in place
/// of a missing cover photo. Fills its parent.
class ProfileBannerFallback extends StatelessWidget {
  const ProfileBannerFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 400.0;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 200.0;
        return Container(
          width: double.infinity,
          height: double.infinity,
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE8F2FC), Color(0xFFC9E0F6), Color(0xFF8DBDEA)],
            ),
          ),
          child: Stack(
            children: [
              // dot grid
              Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
              // soft glows
              _glow(left: -64, top: -96, size: 288, color: Colors.white, opacity: 0.5),
              _glow(right: w * 0.08, bottom: -128, size: 320, color: const Color(0xFF2B7FD0), opacity: 0.3),
              // rings
              Positioned(
                right: w * 0.30,
                top: -h * 0.30,
                child: _ring(224, 28, Colors.white.withOpacity(0.30)),
              ),
              Positioned(
                left: w * 0.38,
                bottom: -80,
                child: _ring(160, 18, const Color(0xFF2B7FD0).withOpacity(0.15)),
              ),
              // fade at the bottom so an overlapping avatar sits cleanly
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: h / 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.white.withOpacity(0.4),
                        Colors.white.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _glow({
    double? left,
    double? top,
    double? right,
    double? bottom,
    required double size,
    required Color color,
    required double opacity,
  }) => Positioned(
    left: left,
    top: top,
    right: right,
    bottom: bottom,
    width: size,
    height: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(opacity), color.withOpacity(0)],
        ),
      ),
    ),
  );

  static Widget _ring(double size, double width, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: width),
    ),
  );
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF2B7FD0).withOpacity(0.35 * 0.4);
    const step = 18.0;
    for (double y = step / 2; y < size.height; y += step) {
      for (double x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Profile photo / logo that falls back to [ProfileAvatarFallback] when the
/// URL is empty or fails to load. Fills its parent.
class ProfileAvatarImage extends StatelessWidget {
  const ProfileAvatarImage({
    super.key,
    required this.url,
    required this.name,
    this.isCompany = false,
    this.fontSize = 30,
  });

  final String? url;
  final List<String?> name;
  final bool isCompany;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final fallback = ProfileAvatarFallback(
      name: name,
      isCompany: isCompany,
      fontSize: fontSize,
    );
    final u = url?.trim() ?? '';
    if (u.isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: u,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, __) => Container(color: const Color(0xFFDBEAFE)),
      errorWidget: (_, __, ___) => fallback,
    );
  }
}

/// Cover photo that falls back to [ProfileBannerFallback] when the URL is
/// empty or fails to load. Fills its parent.
class ProfileBannerImage extends StatelessWidget {
  const ProfileBannerImage({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final u = url?.trim() ?? '';
    if (u.isEmpty) return const ProfileBannerFallback();
    return CachedNetworkImage(
      imageUrl: u,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, __) => const ProfileBannerFallback(),
      errorWidget: (_, __, ___) => const ProfileBannerFallback(),
    );
  }
}
