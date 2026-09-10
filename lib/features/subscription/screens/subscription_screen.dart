import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:giveandtake/core/common/widgets/app_scaffold.dart';
import 'package:giveandtake/core/theme/app_colors.dart';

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
        actions: <Widget>[
          IconButton(
            tooltip: 'Restore purchases',
            icon: const Icon(Icons.restore),
            onPressed: _restorePurchases,
          ),
        ],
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
            onRetry: subscriptionController.initializeSubscriptions,
          );
        }
        if (subscriptionController.subscriptions.isEmpty) {
          return _MessageView(
            icon: Icons.subscriptions_outlined,
            title: 'No subscriptions available',
            message: 'No candidate subscription is available right now.',
            onRetry: subscriptionController.initializeSubscriptions,
          );
        }

        return RefreshIndicator(
          onRefresh: subscriptionController.initializeSubscriptions,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 48),
            itemCount: subscriptionController.subscriptions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 20),
            itemBuilder: (context, index) {
              final product = subscriptionController.subscriptions[index];
              return _CandidatePlanCard(
                product: product,
                onSubscribe: () => _buyProduct(product),
              );
            },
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

class _CandidatePlanCard extends StatelessWidget {
  const _CandidatePlanCard({required this.product, required this.onSubscribe});

  final ProductDetails product;
  final VoidCallback onSubscribe;

  List<String> get _features {
    final lines = product.description
        .split(RegExp(r'[\n•]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    return lines.isEmpty ? const <String>['Candidate premium features'] : lines;
  }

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
          const Text(
            'Premium Plan',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xff2E7DD1),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            product.price,
            style: const TextStyle(
              fontSize: 22,
              color: Color(0xff1A1A1A),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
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
                        fontSize: 13,
                        color: Color(0xff4A4A4A),
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onSubscribe,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xff2E7DD1),
                side: const BorderSide(color: Color(0xff2E7DD1), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'Subscribe',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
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
