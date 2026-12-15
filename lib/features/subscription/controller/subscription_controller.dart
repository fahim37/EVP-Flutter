import 'dart:async';
import 'dart:io';

import 'package:flutx_core/flutx_core.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:giveandtake/core/network/api_client.dart';
import 'package:giveandtake/core/network/constants/api_constants.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';

/// Owns the candidate-only native in-app-purchase subscription flow.
///
/// Apple / Google charge the user, then the backend confirms the purchase with
/// the store and activates Premium. A purchase is only marked complete once the
/// backend has given a definite answer, so a purchase delivered while offline
/// or logged out is kept by the store and retried instead of being lost.
class SubscriptionController extends GetxController {
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  final RxBool isStoreAvailable = false.obs;
  final RxBool isLoading = true.obs;
  final RxBool isPurchasing = false.obs;
  final RxBool isRestoring = false.obs;
  final RxnString purchasingProductId = RxnString();

  /// The free candidate plan, shown before the paid plans as on the web.
  /// Starts with the same wording the website uses and is replaced by the
  /// server's plan record once loaded.
  final Rx<FreePlanInfo> freePlan = FreePlanInfo.fallback.obs;

  /// Purchase-stream batches still being verified with the backend.
  final Set<Future<void>> _inFlightUpdates = <Future<void>>{};

  /// Backend rejection seen during a restore, shown in the restore summary.
  String? _restoreRejection;
  final RxBool isPremiumActive = false.obs;
  final Rxn<DateTime> premiumExpiresAt = Rxn<DateTime>();

  /// 'monthly' or 'yearly' for the plan providing Premium; null when unknown.
  final RxnString premiumTerm = RxnString();
  final RxList<ProductDetails> subscriptions = <ProductDetails>[].obs;
  final RxList<String> notFoundIds = <String>[].obs;

  /// Purchases the backend has not confirmed yet; retried when the
  /// subscription screen opens or is refreshed.
  final Map<String, PurchaseDetails> _unverifiedPurchases =
      <String, PurchaseDetails>{};

  /// Feedback is only shown while the subscription screen is open, so
  /// renewals delivered in the background stay silent.
  bool _isScreenOpen = false;

  /// Backend answers that will not change on retry.
  static const Set<int> _rejectedStatusCodes = <int>{400, 403, 409};

  static const List<String> _androidProductIds = <String>[
    'candidate_monthly',
    'candidate_yearly',
  ];
  static const List<String> _iosProductIds = <String>[
    'com.pooelcentral.giveandtake.candidate.premium',
    'com.pooelcentral.giveandtake.candidate.yearly',
  ];

  /// Non-renewing products: one payment for 12 months of Premium.
  static const Set<String> _yearlyProductIds = <String>{
    'candidate_yearly',
    'com.pooelcentral.giveandtake.candidate.yearly',
  };

  bool isYearlyProduct(String productId) =>
      _yearlyProductIds.contains(productId);

  @override
  void onInit() {
    super.onInit();
    _purchaseSubscription = _inAppPurchase.purchaseStream.listen(
      _onPurchaseUpdates,
      onError: (Object error) {
        DPrint.log('Purchase stream error: $error');
      },
    );
  }

  Future<void> openSubscriptionScreen() async {
    _isScreenOpen = true;
    await refreshSubscriptionScreen();
  }

  void closeSubscriptionScreen() {
    _isScreenOpen = false;
  }

  /// Loads products and Premium status, and retries unconfirmed purchases.
  Future<void> refreshSubscriptionScreen() async {
    await Future.wait<void>(<Future<void>>[
      initializeSubscriptions(),
      refreshPremiumStatus(),
      loadFreePlan(),
    ]);
    await _retryUnverifiedPurchases();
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

  /// Loads the free candidate plan (price 0) from the same plan list the
  /// website shows. Keeps the built-in wording if the request fails.
  Future<void> loadFreePlan() async {
    try {
      final result = await Get.find<ApiClient>().get<List<dynamic>>(
        ApiConstants.subscriptionPlans,
        fromJsonT: (data) => data is List ? data : const <dynamic>[],
      );
      result.fold<void>(
        (failure) => DPrint.log('Free plan unavailable: ${failure.message}'),
        (success) {
          for (final item in success.data) {
            if (item is! Map) continue;
            final price = item['price'];
            if (item['for'] == 'candidate' &&
                item['archived'] != true &&
                price is num &&
                price == 0) {
              freePlan.value = FreePlanInfo.fromJson(item);
              return;
            }
          }
        },
      );
    } catch (error) {
      DPrint.log('Free plan unavailable: $error');
    }
  }

  /// Asks the backend whether the candidate currently has Premium, from any
  /// source (App Store, Google Play or a web payment).
  Future<void> refreshPremiumStatus() async {
    if (!await _hasSession()) return;

    final result = await Get.find<ApiClient>().get<Map<String, dynamic>>(
      ApiConstants.payment.candidateSubscriptionStatus,
      fromJsonT: _asMap,
    );
    result.fold<void>(
      (failure) =>
          DPrint.log('Subscription status unavailable: ${failure.message}'),
      (success) => _applyPremiumStatus(success.data),
    );
  }

  Future<void> buySubscription(ProductDetails product) async {
    if (!_isCandidateProduct(product.id)) {
      throw ArgumentError.value(
        product.id,
        'product.id',
        'Only candidate subscription products are supported in the mobile app.',
      );
    }

    isPurchasing.value = true;
    purchasingProductId.value = product.id;
    try {
      final bool started = await _inAppPurchase.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        isPurchasing.value = false;
        purchasingProductId.value = null;
      }
    } catch (_) {
      isPurchasing.value = false;
      purchasingProductId.value = null;
      rethrow;
    }
  }

  /// Re-sends the store's previous purchases to the backend, then reports
  /// whether Premium is active. Premium bought on another device or on the web
  /// is found through the backend status even when the store returns nothing
  /// (e.g. the iOS twelve-month plan, which StoreKit does not restore).
  Future<void> restorePurchases() async {
    if (isRestoring.value) return;
    if (!await _hasSession()) {
      _notify('Log in required', 'Log in to restore your purchases.');
      return;
    }

    isRestoring.value = true;
    _restoreRejection = null;
    try {
      await _inAppPurchase.restorePurchases();
      // Restored purchases arrive on the purchase stream shortly after the
      // store call returns; give them a moment, then wait for verification.
      await Future<void>.delayed(const Duration(seconds: 2));
      while (_inFlightUpdates.isNotEmpty) {
        await Future.wait<void>(_inFlightUpdates.toList());
      }
      await refreshPremiumStatus();

      if (isPremiumActive.value) {
        final DateTime? expiresAt = premiumExpiresAt.value;
        _notify(
          'Purchases restored',
          expiresAt == null
              ? 'Your Premium subscription is active.'
              : 'Your Premium subscription is active until '
                    '${expiresAt.day}/${expiresAt.month}/${expiresAt.year}.',
        );
      } else {
        _notify(
          'Nothing to restore',
          _restoreRejection ??
              'No active Premium purchase was found for this account.',
        );
      }
    } catch (error) {
      DPrint.log('Restore purchases error: $error');
      _notify('Restore failed', 'Could not restore purchases. Please try again.');
    } finally {
      isRestoring.value = false;
      _restoreRejection = null;
    }
  }

  /// Tracks stream handling so a restore can wait for verification to finish.
  void _onPurchaseUpdates(List<PurchaseDetails> purchases) {
    final Future<void> update = _handlePurchaseUpdates(purchases);
    _inFlightUpdates.add(update);
    update.whenComplete(() => _inFlightUpdates.remove(update));
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final PurchaseDetails purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          DPrint.log('Candidate purchase is pending: ${purchase.productID}');
          break;
        case PurchaseStatus.error:
          isPurchasing.value = false;
          purchasingProductId.value = null;
          DPrint.log(
            'Candidate purchase error: '
            '${purchase.error?.message ?? 'Unknown error'}',
          );
          _notify(
            'Purchase failed',
            purchase.error?.message ?? 'The purchase could not be completed.',
          );
          break;
        case PurchaseStatus.canceled:
          isPurchasing.value = false;
          purchasingProductId.value = null;
          DPrint.log('Candidate purchase cancelled: ${purchase.productID}');
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (!_isCandidateProduct(purchase.productID)) {
            DPrint.log('Ignoring unsupported product: ${purchase.productID}');
            break;
          }
          final bool settled = await _verifyPurchaseOnServer(purchase);
          isPurchasing.value = false;
          purchasingProductId.value = null;
          if (!settled) {
            // Left incomplete so the store keeps it; retried later.
            _unverifiedPurchases[_purchaseKey(purchase)] = purchase;
            continue;
          }
          _unverifiedPurchases.remove(_purchaseKey(purchase));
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

  /// Sends the purchase to the backend, which confirms it with Apple / Google
  /// and activates Premium. Returns true once the backend gave a definite
  /// answer; false (logged out, offline, server error) keeps it for a retry.
  Future<bool> _verifyPurchaseOnServer(PurchaseDetails purchase) async {
    if (!await _hasSession()) {
      DPrint.log(
        'Purchase verification waits for login: ${purchase.productID}',
      );
      return false;
    }

    final result = await Get.find<ApiClient>().post<Map<String, dynamic>>(
      ApiConstants.payment.verifyStorePurchase,
      data: <String, dynamic>{
        'platform': Platform.isIOS ? 'ios' : 'android',
        'productId': purchase.productID,
        if (Platform.isIOS) 'transactionId': purchase.purchaseID,
        if (Platform.isAndroid)
          'purchaseToken': purchase.verificationData.serverVerificationData,
      },
      fromJsonT: _asMap,
    );

    return result.fold<bool>(
      (failure) {
        DPrint.log(
          'Purchase verification failed '
          '(${failure.statusCode}): ${failure.message}',
        );
        if (_rejectedStatusCodes.contains(failure.statusCode)) {
          if (isRestoring.value) {
            _restoreRejection = failure.message;
          } else {
            _notify('Subscription not activated', failure.message);
          }
          return true;
        }
        const String pendingMessage =
            'Your payment was received, but Premium could not be activated yet. '
            'Pull down on this screen to try again.';
        if (isRestoring.value) {
          _restoreRejection = pendingMessage;
        } else {
          _notify('Activation pending', pendingMessage);
        }
        return false;
      },
      (success) {
        _applyPremiumStatus(success.data);
        // A restore reports one summary once every purchase is processed.
        if (isRestoring.value) return true;
        if (isPremiumActive.value) {
          _notify('Premium activated', 'Your Premium subscription is active.');
        } else {
          _notify(
            'Subscription inactive',
            'This subscription is no longer active.',
          );
        }
        return true;
      },
    );
  }

  void _applyPremiumStatus(Map<String, dynamic> data) {
    isPremiumActive.value = data['isPremium'] == true;
    final Object? expiresAt = data['expiresAt'];
    premiumExpiresAt.value = expiresAt is String
        ? DateTime.tryParse(expiresAt)?.toLocal()
        : null;
    final Object? term = data['term'];
    premiumTerm.value = isPremiumActive.value && term is String ? term : null;
  }

  Future<void> _retryUnverifiedPurchases() async {
    if (_unverifiedPurchases.isEmpty) return;
    await _handlePurchaseUpdates(_unverifiedPurchases.values.toList());
  }

  Future<bool> _hasSession() async {
    final String? token = await Get.find<AuthStorageService>().getAccessToken();
    return token != null && token.trim().isNotEmpty;
  }

  void _notify(String title, String message) {
    if (!_isScreenOpen) return;
    Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
  }

  static String _purchaseKey(PurchaseDetails purchase) =>
      purchase.purchaseID ?? purchase.verificationData.serverVerificationData;

  static Map<String, dynamic> _asMap(dynamic json) =>
      json is Map<String, dynamic> ? json : <String, dynamic>{};

  @override
  void onClose() {
    _purchaseSubscription?.cancel();
    super.onClose();
  }
}

/// Title and features of the free candidate plan.
class FreePlanInfo {
  const FreePlanInfo({required this.title, required this.features});

  static const FreePlanInfo fallback = FreePlanInfo(
    title: 'Basic Plan (Free)',
    features: <String>[
      'Record or upload a 30-second Elevator Video Pitch©',
      'Apply for jobs with Elevator Video Pitch©',
      'Receive recruiter updates',
    ],
  );

  factory FreePlanInfo.fromJson(Map<dynamic, dynamic> json) {
    final title = (json['title'] ?? '').toString().trim();
    final features = (json['features'] is List)
        ? (json['features'] as List)
              .map((feature) => feature.toString().trim())
              .where((feature) => feature.isNotEmpty)
              .toList()
        : <String>[];
    return FreePlanInfo(
      title: title.isEmpty ? fallback.title : title,
      features: features.isEmpty ? fallback.features : features,
    );
  }

  final String title;
  final List<String> features;
}
