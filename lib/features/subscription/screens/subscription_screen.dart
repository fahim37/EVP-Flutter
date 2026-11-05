import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:giveandtake/core/common/widgets/app_scaffold.dart';
import 'package:giveandtake/core/theme/app_colors.dart';
import 'package:giveandtake/features/home_static_screens/presentation/screen/Terms_screen.dart';
import 'package:giveandtake/features/home_static_screens/presentation/screen/privacy_policy.dart';

import '../controller/subscription_controller.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late final SubscriptionController subscriptionController;

  @override
  void initState() {
    super.initState();
    subscriptionController = Get.isRegistered<SubscriptionController>()
        ? Get.find<SubscriptionController>()
        : Get.put(SubscriptionController());
    subscriptionController.openSubscriptionScreen();
  }

  @override
  void dispose() {
    subscriptionController.closeSubscriptionScreen();
    super.dispose();
  }

  Future<void> _buyProduct(ProductDetails product) async {
    try {
      await subscriptionController.buySubscription(product);
    } catch (error) {
      Get.snackbar(
        'Purchase could not start',
        error.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.textBlack),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Candidate Subscription',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textBlack,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Choose the plan that fits you best',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xff8593A3),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        // actions: <Widget>[
        //   IconButton(
        //     tooltip: 'Restore purchases',
        //     icon: const Icon(Icons.restore),
        //     onPressed: _restorePurchases,
        //   ),
        // ],
      ),
      body: Obx(() {
        if (subscriptionController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!subscriptionController.isStoreAvailable.value) {
          return _MessageView(
            icon: Icons.storefront_outlined,
            title: 'Store unavailable',
            message: 'The app store is not available on this device.',
            onRetry: subscriptionController.refreshSubscriptionScreen,
          );
        }
        if (subscriptionController.subscriptions.isEmpty) {
          return _MessageView(
            icon: Icons.subscriptions_outlined,
            title: 'No subscriptions available',
            message: 'No candidate subscription is available right now.',
            onRetry: subscriptionController.refreshSubscriptionScreen,
          );
        }

        // Read here so Obx rebuilds the cards when these change.
        final bool isPremiumActive =
            subscriptionController.isPremiumActive.value;
        final DateTime? premiumExpiresAt =
            subscriptionController.premiumExpiresAt.value;
        final String? premiumTerm = subscriptionController.premiumTerm.value;
        final bool isPurchaseInProgress =
            subscriptionController.isPurchasing.value;
        final String? purchasingProductId =
            subscriptionController.purchasingProductId.value;
        final List<ProductDetails> products = subscriptionController
            .subscriptions
            .toList();
        final bool hasYearly = products.any(
          (product) => subscriptionController.isYearlyProduct(product.id),
        );

        return RefreshIndicator(
          onRefresh: subscriptionController.refreshSubscriptionScreen,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 48),
            children: [
              for (final ProductDetails product in products) ...[
                _CandidatePlanCard(
                  product: product,
                  isYearly: subscriptionController.isYearlyProduct(product.id),
                  state: _planState(
                    isYearly: subscriptionController.isYearlyProduct(
                      product.id,
                    ),
                    isPremiumActive: isPremiumActive,
                    premiumTerm: premiumTerm,
                  ),
                  expiresAt: premiumExpiresAt,
                  isPurchasing: purchasingProductId == product.id,
                  isPurchaseInProgress: isPurchaseInProgress,
                  onSubscribe: () => _buyProduct(product),
                ),
                const SizedBox(height: 20),
              ],
              _SubscriptionTerms(hasYearly: hasYearly),
            ],
          ),
        );
      }),
    );
  }

  Future<void> _restorePurchases() async {
    try {
      await subscriptionController.restorePurchases();
      if (!mounted) return;
      Get.snackbar(
        'Restore started',
        'Checking your previous purchases...',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (error) {
      Get.snackbar(
        'Restore failed',
        error.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

/// How a plan card relates to the candidate's current Premium.
enum _PlanState {
  available,
  subscribed,

  /// A yearly plan already covers what the monthly plan gives.
  included,

  /// On monthly and may switch to yearly, but must cancel monthly themselves.
  upgradeFromMonthly,
}

_PlanState _planState({
  required bool isYearly,
  required bool isPremiumActive,
  required String? premiumTerm,
}) {
  if (!isPremiumActive) return _PlanState.available;
  final String cardTerm = isYearly ? 'yearly' : 'monthly';
  // Older backends do not report the term: treat Premium as covering every plan.
  if (premiumTerm == null || premiumTerm == cardTerm) {
    return _PlanState.subscribed;
  }
  return isYearly ? _PlanState.upgradeFromMonthly : _PlanState.included;
}

String _formatDate(DateTime date) {
  const List<String> months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _CandidatePlanCard extends StatelessWidget {
  const _CandidatePlanCard({
    required this.product,
    required this.isYearly,
    required this.state,
    required this.expiresAt,
    required this.isPurchasing,
    required this.isPurchaseInProgress,
    required this.onSubscribe,
  });

  final ProductDetails product;
  final bool isYearly;
  final _PlanState state;
  final DateTime? expiresAt;
  final bool isPurchasing;
  final bool isPurchaseInProgress;
  final VoidCallback onSubscribe;

  bool get _canBuy =>
      state == _PlanState.available || state == _PlanState.upgradeFromMonthly;

  String get _buttonLabel {
    switch (state) {
      case _PlanState.subscribed:
        return 'Subscribed';
      case _PlanState.included:
        return 'Included in your plan';
      case _PlanState.available:
      case _PlanState.upgradeFromMonthly:
        return isYearly ? 'Subscribe annually' : 'Subscribe monthly';
    }
  }

  String get _planTitle =>
      isYearly ? 'Premium 12-Month Plan' : 'Premium 1-Month Plan';

  List<String> get _features => isYearly
      ? const <String>[
          '12 Months Plan',
          'CV Review and Feedback',
          'EV Pitch Review and Feedback',
        ]
      : const <String>['60-second Elevator Video Pitch©'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffE5E9F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _planTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xff2E7DD1),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xff2E7DD1)),
                ),
                child: Text(
                  isYearly ? 'Annual' : 'Monthly',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xff2E7DD1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: product.price,
                  style: const TextStyle(
                    fontSize: 30,
                    color: Color(0xff1A1A1A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' / ${isYearly ? 'year' : 'month'}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xff8593A3),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'What you will get',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xff8593A3),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          ..._features.map(
            (feature) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified,
                    color: Color(0xff2E7DD1),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      feature,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xff2B2F33),
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (state == _PlanState.subscribed && expiresAt != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Active until ${_formatDate(expiresAt!)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xff2E7DD1),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (state == _PlanState.upgradeFromMonthly)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'You are on the monthly plan. Cancel it in your '
                '${Platform.isIOS ? 'App Store' : 'Google Play'} settings so '
                'you are not charged for both.',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xff8593A3),
                  height: 1.3,
                ),
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: !_canBuy || isPurchaseInProgress ? null : onSubscribe,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xff2E7DD1),
                side: const BorderSide(color: Color(0xff2E7DD1), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: isPurchasing
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _buttonLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Auto-renewal disclosure and legal links required for store subscriptions.
class _SubscriptionTerms extends StatelessWidget {
  const _SubscriptionTerms({required this.hasYearly});

  final bool hasYearly;

  @override
  Widget build(BuildContext context) {
    final String account = Platform.isIOS ? 'Apple ID' : 'Google Play account';
    final String store = Platform.isIOS ? 'App Store' : 'Google Play';

    return Column(
      // children: [
      //   Text(
      //     'Payment is charged to your $account when you confirm the purchase. '
      //     'The monthly subscription renews automatically each month unless it '
      //     'is cancelled at least 24 hours before the end of the current '
      //     'period. You can manage or cancel it at any time in your $store '
      //     'account settings.'
      //     '${hasYearly ? ' The annual plan is a one-time payment for 12 months '
      //               'of Premium and does not renew automatically.' : ''}',
      //     textAlign: TextAlign.center,
      //     style: const TextStyle(
      //       fontSize: 11,
      //       color: Color(0xff8593A3),
      //       height: 1.4,
      //     ),
      //   ),
      //   const SizedBox(height: 8),
      //   Wrap(
      //     alignment: WrapAlignment.center,
      //     children: [
      //       TextButton(
      //         onPressed: () => Get.to(() => TermsandConditions()),
      //         child: const Text('Terms of Use'),
      //       ),
      //       TextButton(
      //         onPressed: () => Get.to(() => PrivacyPolicy()),
      //         child: const Text('Privacy Policy'),
      //       ),
      //     ],
      //   ),
      // ],
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: const Color(0xff8593A3)),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
