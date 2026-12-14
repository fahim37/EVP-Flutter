import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// One social/website link input: platform icon + label, an example URL as
/// the hint, and a clear (x) button so removing a link is a single tap.
///
/// Used by the candidate, recruiter and company edit forms so they look and
/// behave the same. Leaving the field empty means "no link" for that platform.
class SocialLinkField extends StatelessWidget {
  const SocialLinkField({
    super.key,
    required this.platform,
    required this.controller,
    this.label,
    this.focusNode,
    this.validator,
    this.maxLength,
    this.decoration,
    this.textInputAction = TextInputAction.next,
  });

  /// Platform name used for the icon and example URL, e.g. "LinkedIn",
  /// "Twitter", "Company Website", "Portfolio".
  final String platform;

  /// Text shown above the field; defaults to [platform].
  final String? label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final int? maxLength;

  /// Base decoration of the host form, so the field keeps the form's style.
  final InputDecoration? decoration;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    final meta = _platformMeta(platform);
    final title = label ?? meta.title ?? platform;
    final base =
        decoration ??
        InputDecoration(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _icon(meta),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final hasText = value.text.isNotEmpty;
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              maxLength: maxLength,
              buildCounter:
                  (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
              keyboardType: TextInputType.url,
              textInputAction: textInputAction,
              autocorrect: false,
              enableSuggestions: false,
              validator: validator,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: base.copyWith(
                hintText: meta.example,
                hintStyle: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
                suffixIcon: hasText
                    ? IconButton(
                        tooltip: 'Remove $title link',
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Color(0xFF6B7280),
                        ),
                        onPressed: controller.clear,
                      )
                    : null,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _icon(_PlatformMeta meta) {
    final icon = meta.icon;
    if (icon is FaIconData) {
      return FaIcon(icon, size: 16, color: meta.color);
    }
    return Icon(icon as IconData, size: 18, color: meta.color);
  }
}

class _PlatformMeta {
  const _PlatformMeta(this.icon, this.color, this.example, [this.title]);

  final Object icon;
  final Color color;
  final String example;
  final String? title;
}

_PlatformMeta _platformMeta(String platform) {
  switch (platform.trim().toLowerCase()) {
    case 'linkedin':
      return const _PlatformMeta(
        FontAwesomeIcons.linkedin,
        Color(0xFF0A66C2),
        'https://linkedin.com/in/your-name',
      );
    case 'twitter':
    case 'x':
      return const _PlatformMeta(
        FontAwesomeIcons.xTwitter,
        Color(0xFF111827),
        'https://x.com/your-handle',
        'X (Twitter)',
      );
    case 'facebook':
      return const _PlatformMeta(
        FontAwesomeIcons.facebook,
        Color(0xFF1877F2),
        'https://facebook.com/your-page',
      );
    case 'tiktok':
      return const _PlatformMeta(
        FontAwesomeIcons.tiktok,
        Color(0xFF111827),
        'https://tiktok.com/@your-handle',
      );
    case 'instagram':
      return const _PlatformMeta(
        FontAwesomeIcons.instagram,
        Color(0xFFE4405F),
        'https://instagram.com/your-handle',
      );
    case 'upwork':
      return const _PlatformMeta(
        FontAwesomeIcons.upwork,
        Color(0xFF14A800),
        'https://upwork.com/freelancers/your-profile',
      );
    case 'fiverr':
      return const _PlatformMeta(
        Icons.business_center,
        Color(0xFF1DBF73),
        'https://fiverr.com/your-profile',
      );
    default:
      return const _PlatformMeta(
        Icons.language,
        Color(0xFF2B7FD0),
        'https://your-website.com',
      );
  }
}
