import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/utils/launch_email.dart';
import '../../../chatbot/presentation/widgets/chatbot_navigation.dart';
import '../../data/models/site_footer.dart';
import '../../data/repositories/site_footer_repository.dart';
import 'elevator_pitch_navigation.dart';

const _brand = Color(0xFF2B7FD0);
const _muted = Color(0xE6FFFFFF);

/// The website's footer: same wording, links and company details.
class HomeFooter extends StatefulWidget {
  const HomeFooter({super.key, this.load = fetchSiteFooter, this.onOpen});

  final Future<SiteFooter> Function() load;

  /// Opens a footer link. Defaults to the matching app screen.
  final void Function(String href)? onOpen;

  @override
  State<HomeFooter> createState() => _HomeFooterState();
}

class _HomeFooterState extends State<HomeFooter> {
  SiteFooter _footer = const SiteFooter();

  @override
  void initState() {
    super.initState();
    widget.load().then((footer) {
      if (mounted) setState(() => _footer = footer);
    });
  }

  void _open(String href) => (widget.onOpen ?? _openFooterLink)(href);

  @override
  Widget build(BuildContext context) {
    final footer = _footer;
    return Container(
      width: double.infinity,
      color: _brand,
      // The bottom space keeps the last line above the floating chat button.
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        88 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'assets/images/app_logo_white.png',
            height: 60,
            semanticLabel: 'Elevator Video Pitch',
          ),
          if (footer.tagline.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(footer.tagline, style: _bodyStyle),
          ],
          const SizedBox(height: 8),
          if (footer.address.isNotEmpty)
            _ContactRow(icon: Icons.location_on_outlined, text: footer.address),
          if (footer.email.isNotEmpty)
            _ContactRow(
              icon: Icons.mail_outline,
              text: footer.email,
              onTap: () => launchEmail(footer.email),
            ),
          if (footer.phone.isNotEmpty)
            _ContactRow(
              icon: Icons.phone_outlined,
              text: footer.phone,
              onTap: () => _launchPhone(dialableNumber(footer.phone)),
            ),
          for (final column in footer.columns)
            _Column(column: column, onOpen: _open),
          _StoreBadge(footer: footer),
          const SizedBox(height: 24),
          const Divider(color: Color(0x4DFFFFFF), height: 1),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                if (footer.legal.isNotEmpty)
                  Text(
                    footer.legal,
                    style: _legalStyle,
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 8),
                Text(
                  footer.copyrightFor(DateTime.now().year),
                  style: _legalStyle,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _bodyStyle = TextStyle(fontSize: 14, color: _muted, height: 1.4);
const _legalStyle = TextStyle(fontSize: 12, color: _muted, height: 1.5);

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: _muted, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: _bodyStyle)),
        ],
      ),
    ),
  );
}

class _Column extends StatelessWidget {
  const _Column({required this.column, required this.onOpen});

  final FooterColumn column;
  final void Function(String href) onOpen;

  @override
  Widget build(BuildContext context) {
    final button = column.button;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (column.title.isNotEmpty)
            Text(
              column.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          if (button != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => onOpen(button.href),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _brand,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(
                button.label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          for (final link in column.links)
            InkWell(
              onTap: () => onOpen(link.href),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(link.label, style: _bodyStyle),
              ),
            ),
        ],
      ),
    );
  }
}

/// Only the store for this device: Apple rejects apps that
/// promote another platform (App Store Review Guideline 2.3.10).
class _StoreBadge extends StatelessWidget {
  const _StoreBadge({required this.footer});

  final SiteFooter footer;

  @override
  Widget build(BuildContext context) {
    final apple = defaultTargetPlatform == TargetPlatform.iOS;
    final url = apple ? footer.appStore : footer.googlePlay;
    if (!footer.showAppBadges || url.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Center(
        child: Material(
          color: Colors.black,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _launchExternal(url),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaIcon(
                    apple
                        ? FontAwesomeIcons.apple
                        : FontAwesomeIcons.googlePlay,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        apple ? 'Download on the' : 'GET IT ON',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        apple ? 'App Store' : 'Google Play',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "+44 0203 954 2530" is written with the UK trunk zero, which can't be dialled
/// after the country code.
String dialableNumber(String phone) => phone
    .replaceAll(RegExp(r'[^0-9+]'), '')
    .replaceFirst(RegExp(r'^\+440'), '+44');

/// Opens the app's own screen for a website link, or the website when the app
/// has no such screen.
void _openFooterLink(String href) {
  if (href == '/elevator-video-pitch') {
    openElevatorPitch();
  } else if (const [
    'candidate',
    'recruiter',
    'company',
  ].any((role) => chatbotScreen(href, role) != null)) {
    openChatbotPage(href);
  } else {
    _launchExternal(href);
  }
}

Future<void> _launchExternal(String href) async {
  final uri = Uri.tryParse(ApiConstants.webBaseUrl)?.resolve(href);
  if (uri == null ||
      !const ['https', 'http', 'mailto', 'tel'].contains(uri.scheme)) {
    return;
  }
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Reported below.
  }
  Get.snackbar(
    'Error',
    'Could not open the link',
    snackPosition: SnackPosition.BOTTOM,
  );
}

// Helper method to launch phone dialer
Future<void> _launchPhone(String phoneNumber) async {
  final Uri phoneUri = Uri.parse('tel:$phoneNumber');
  try {
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri, mode: LaunchMode.externalApplication);
    } else {
      Get.snackbar(
        'Error',
        'Could not open phone dialer',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  } catch (e) {
    Get.snackbar(
      'Error',
      'Could not open phone dialer: $e',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
