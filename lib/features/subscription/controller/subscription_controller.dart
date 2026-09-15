import 'dart:async';
import 'dart:io';

import 'package:flutx_core/flutx_core.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Owns the candidate-only native in-app-purchase subscription flow.
class SubscriptionController extends GetxController {
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  final RxBool isStoreAvailable = false.obs;
  final RxBool isLoading = false.obs;
  final RxList<ProductDetails> subscriptions = <ProductDetails>[].obs;
  final RxList<String> notFoundIds = <String>[].obs;

  static const List<String> _androidProductIds = <String>['candidate_monthly'];
  static const List<String> _iosProductIds = <String>[
    'com.pooelcentral.giveandtake.candidate.premium',
  ];

  @override
  void onInit() {
    super.onInit();
    _purchaseSubscription = _inAppPurchase.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        DPrint.log('Purchase stream error: $error');
      },
    );
    initializeSubscriptions();
  }

  Future<void> initializeSubscriptions() async {
    isLoading.value = true;
    try {
      isStoreAvailable.value = await _inAppPurchase.isAvailable();
      if (isStoreAvailable.value) {
        await loadSubscriptions();
      }
    } catch (error, stackTrace) {
      DPrint.log('Subscription initialization error: $error');
      DPrint.log('$stackTrace');
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<ProductDetails>> loadSubscriptions() async {
    final List<String> displayOrder;
    if (Platform.isAndroid) {
      displayOrder = _androidProductIds;
    } else if (Platform.isIOS) {
      displayOrder = _iosProductIds;
    } else {
      throw UnsupportedError(
        'In-app subscriptions are supported only on Android and iOS.',
      );
    }

    final ProductDetailsResponse response = await _inAppPurchase
        .queryProductDetails(displayOrder.toSet());
    if (response.error != null) {
      throw StateError(
        'Could not load subscriptions: ${response.error!.message}',
      );
    }

    final List<ProductDetails> orderedProducts =
        List<ProductDetails>.from(response.productDetails)..sort((a, b) {
          final int rankA = displayOrder.indexOf(a.id);
          final int rankB = displayOrder.indexOf(b.id);
          return rankA.compareTo(rankB);
        });

    subscriptions.assignAll(orderedProducts);
    notFoundIds.assignAll(response.notFoundIDs);
    return orderedProducts;
  }

  Future<void> buySubscription(ProductDetails product) async {
    if (!_isCandidateProduct(product.id)) {
      throw ArgumentError.value(
        product.id,
        'product.id',
        'Only candidate subscription products are supported in the mobile app.',
      );
    }

    await _inAppPurchase.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  Future<void> restorePurchases() => _inAppPurchase.restorePurchases();

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final PurchaseDetails purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          DPrint.log('Candidate purchase is pending: ${purchase.productID}');
          break;
        case PurchaseStatus.error:
          DPrint.log(
            'Candidate purchase error: '
            '${purchase.error?.message ?? 'Unknown error'}',
          );
          break;
        case PurchaseStatus.canceled:
          DPrint.log('Candidate purchase cancelled: ${purchase.productID}');
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (!_isCandidateProduct(purchase.productID)) {
            DPrint.log('Ignoring unsupported product: ${purchase.productID}');
            break;
          }
          final bool verified = await _verifyPurchaseOnServer(purchase);
          if (!verified) {
            DPrint.log('Purchase verification failed: ${purchase.productID}');
            continue;
          }
          await _grantCandidateSubscriptionAccess(purchase);
          break;
      }

      if (purchase.pendingCompletePurchase) {
        await _inAppPurchase.completePurchase(purchase);
      }
    }
  }

  bool _isCandidateProduct(String productId) {
    return _androidProductIds.contains(productId) ||
        _iosProductIds.contains(productId);
  }

  Future<bool> _verifyPurchaseOnServer(PurchaseDetails purchase) async {
    // TODO: Send the receipt/token to the backend and return its verification
    // result before granting the candidate entitlement.
    return true;
  }

  Future<void> _grantCandidateSubscriptionAccess(
    PurchaseDetails purchase,
  ) async {
    DPrint.log('Grant candidate subscription access: ${purchase.productID}');
  }

  @override
  void onClose() {
    _purchaseSubscription?.cancel();
    super.onClose();
  }
}
