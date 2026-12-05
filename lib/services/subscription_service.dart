import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

// App Store Connect / Google Play Console に登録するプロダクトID
const String kMonthlySubId = 'clock_learning_premium_monthly';
const String kYearlySubId = 'clock_learning_premium_yearly';

/// サブスクリプション管理サービス
/// App Store (iOS) / Google Play (Android) のサブスクリプションを管理する
class SubscriptionService extends ChangeNotifier {
  static const Set<String> _productIds = {kMonthlySubId, kYearlySubId};
  static const String _premiumKey = 'is_premium';

  bool _isPremium = false;
  bool _isLoading = true;
  bool _storeAvailable = false;
  List<ProductDetails> _products = [];
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  String? _purchaseError;

  /// ユーザー操作による復元中に、対象商品の購入が1件でも流れてきたか
  bool _sawEntitlementDuringRestore = false;

  /// [_syncEntitlements] の呼び出し世代。起動時の確認とボタンでの復元が重なったとき、
  /// 最新の呼び出しだけが解除できるようにする（古い呼び出しは解除しない）。
  int _syncGeneration = 0;

  bool get isPremium => _isPremium;
  bool get isLoading => _isLoading;
  bool get storeAvailable => _storeAvailable;
  List<ProductDetails> get products => _products;
  String? get purchaseError => _purchaseError;

  ProductDetails? get monthlyProduct =>
      _products.where((p) => p.id == kMonthlySubId).firstOrNull;
  ProductDetails? get yearlyProduct =>
      _products.where((p) => p.id == kYearlySubId).firstOrNull;

  /// 注入された [InAppPurchase]。省略時は [InAppPurchase.instance] を使う。
  ///
  /// テストでモックを差し込むための口。`InAppPurchase.instance` は最初に参照した時点で
  /// 実行プラットフォームの実装を登録してしまう（`flutter test` の既定は android）ため、
  /// `InAppPurchasePlatform.instance` を差し替える方式ではモックが上書きされる。
  final InAppPurchase? _injectedIap;

  /// 復元リクエスト後、`purchaseStream` に流れてくる結果を待つ時間。
  final Duration _restoreSettleDelay;

  // 省略時は従来どおり初回参照を遅延させる（コンストラクタで触らない）
  InAppPurchase get _iap => _injectedIap ?? InAppPurchase.instance;

  SubscriptionService({
    InAppPurchase? inAppPurchase,
    Duration restoreSettleDelay = const Duration(seconds: 2),
  })  : _injectedIap = inAppPurchase,
        _restoreSettleDelay = restoreSettleDelay {
    _initialize();
  }

  Future<void> _initialize() async {
    // キャッシュされたプレミアム状態を先に読み込む（UI ブロックを防ぐ）
    final prefs = await SharedPreferences.getInstance();
    _isPremium = prefs.getBool(_premiumKey) ?? false;
    notifyListeners();

    final isAvailable = await _iap.isAvailable();
    _storeAvailable = isAvailable;

    if (!isAvailable) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    // 購入ストリームを監視
    _purchaseSubscription = _iap.purchaseStream.listen(
      _handlePurchaseUpdate,
      onError: (dynamic error) {
        debugPrint('Purchase stream error: $error');
      },
    );

    await _loadProducts();

    // 以前の購入を復元し、いま有効な権利があるかを確かめる（Apple の要件：起動時に復元を試みる）。
    // 解約・期限切れで権利が無くなっていれば、ここで保存済みのプレミアムを解除する。
    await _syncEntitlements(showErrors: false);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadProducts() async {
    final response =
        await _iap.queryProductDetails(_productIds);
    if (response.notFoundIDs.isNotEmpty) {
      debugPrint('Store products not found: ${response.notFoundIDs}');
    }
    _products = response.productDetails;
    notifyListeners();
  }

  Future<void> _handlePurchaseUpdate(
    List<PurchaseDetails> purchaseDetailsList,
  ) async {
    for (final purchase in purchaseDetailsList) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (_productIds.contains(purchase.productID)) {
            _sawEntitlementDuringRestore = true;
            await _setPremium(true);
          }
          // in_app_purchase 3.x では pendingCompletionData が廃止されたため
          // purchased / restored 時は常に completePurchase を呼ぶ
          await _iap.completePurchase(purchase);
          _purchaseError = null;
          break;
        case PurchaseStatus.error:
          _purchaseError = purchase.error?.message ?? 'こうにゅうにしっぱいしました';
          notifyListeners();
          break;
        case PurchaseStatus.canceled:
          _purchaseError = null;
          notifyListeners();
          break;
        case PurchaseStatus.pending:
          break;
      }
    }
  }

  /// サブスクリプションを購入する
  Future<bool> purchaseSubscription(ProductDetails product) async {
    _purchaseError = null;
    notifyListeners();
    try {
      final param = PurchaseParam(productDetails: product);
      return await _iap.buyNonConsumable(
        purchaseParam: param,
      );
    } catch (e) {
      _purchaseError = 'こうにゅうにしっぱいしました';
      notifyListeners();
      return false;
    }
  }

  /// 以前の購入を復元する（Apple審査要件: Restore Purchases ボタン必須）
  ///
  /// 有効な権利が1件も見つからなかった場合は、キャッシュしている `is_premium` を
  /// false に戻す。詳細は [_syncEntitlements] を参照。
  Future<void> restorePurchases() => _syncEntitlements(showErrors: true);

  /// ストアに問い合わせて、いま有効な権利があるかでプレミアム状態を合わせる。
  ///
  /// StoreKit 2（in_app_purchase_storekit 0.4.0 以降の既定）の復元は
  /// `Transaction.currentEntitlements`、つまり**いま有効な権利だけ**を返す。
  /// 解約して期限が切れた購入や返金された購入は返らないので、
  /// 「対象商品が1件も届かない」ことを「権利なし」と見なして解除できる。
  /// 別の Apple ID に切り替えた場合や、端末側のキャッシュだけが残っている場合も同じ。
  ///
  /// ただし通信できないときも StoreKit は例外なく空で終わることがあるため、
  /// ストアに実際に接続できたことを確かめた場合だけ解除する。
  ///
  /// [showErrors] が false（起動時の自動確認）のときは、失敗してもエラーを表示しない。
  Future<void> _syncEntitlements({required bool showErrors}) async {
    if (showErrors) _purchaseError = null;
    final generation = ++_syncGeneration;
    _sawEntitlementDuringRestore = false;
    try {
      await _iap.restorePurchases();

      // 復元されたトランザクションは purchaseStream に非同期で届くため待機する
      await Future.delayed(_restoreSettleDelay);

      if (!_sawEntitlementDuringRestore && _isPremium) {
        // 「イベントなし」を「権利なし」と見なすと、機内モードで復元した有料ユーザーを
        // 締め出してしまう。ストアに実際に接続できたことを確認できた場合だけ解除する。
        if (await _canReachStore()) {
          // 接続確認を待つ間に権利が届いた場合や、後から別の確認が始まった場合は解除しない
          if (!_sawEntitlementDuringRestore && generation == _syncGeneration) {
            await _setPremium(false);
          }
        } else if (showErrors) {
          _purchaseError = 'こうにゅうのふくげんにしっぱいしました';
          notifyListeners();
        }
      }
    } catch (e) {
      // 通信エラー等では権利を取り消さない（誤って有料ユーザーを締め出さないため）
      if (showErrors) {
        _purchaseError = 'こうにゅうのふくげんにしっぱいしました';
        notifyListeners();
      }
    }
  }

  /// ストアに接続でき、商品情報を取得できるか。
  ///
  /// 表示中の [_products] は書き換えない（オフライン時に空で上書きしないため）。
  Future<bool> _canReachStore() async {
    try {
      final response = await _iap.queryProductDetails(_productIds);
      return response.error == null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _setPremium(bool value) async {
    _isPremium = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, value);
    notifyListeners();
  }

  /// デバッグ用：プレミアム状態を手動設定
  Future<void> debugSetPremium(bool value) async {
    if (kDebugMode) {
      await _setPremium(value);
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }
}
