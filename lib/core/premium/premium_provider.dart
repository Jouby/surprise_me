import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../utils/error_utils.dart';

class PremiumProvider extends ChangeNotifier {
  static const _entitlement = 'premium';
  static const _appleApiKey = 'appl_yNRtTwKxQbUGqaAJrUBlcRNzRud';
  static const _googleApiKey = 'goog_mFlzUvgfzXIdJHMjMgkrwKAikYs';

  bool _isPremium = false;
  bool _isLoading = true;
  String? _error;
  bool? _debugOverride;
  String? _priceString;

  bool get isPremium =>
      kDebugMode ? (_debugOverride ?? _isPremium) : _isPremium;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get priceString => _priceString;

  Future<void> init() async {
    try {
      final apiKey = Platform.isIOS ? _appleApiKey : _googleApiKey;
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
      await Purchases.configure(PurchasesConfiguration(apiKey));
      await _refresh();
    } catch (e, st) {
      unawaited(Sentry.captureException(e, stackTrace: st));
      _isLoading = false;
      _error = errorMessageRaw(e);
      notifyListeners();
    }
  }

  Future<void> _refresh() async {
    try {
      final info = await Purchases.getCustomerInfo();
      _isPremium = info.entitlements.active.containsKey(_entitlement);
    } catch (_) {}
    _isLoading = false;
    unawaited(_fetchPrice());
    notifyListeners();
  }

  /// Récupère le package « lifetime » de l'offering courante.
  /// Si le package n'est pas typé lifetime côté RevenueCat (identifiant
  /// personnalisé), on se rabat sur le premier package disponible.
  Package? _lifetimePackage(Offerings offerings) {
    final current = offerings.current;
    if (current == null) return null;
    return current.lifetime ??
        (current.availablePackages.isNotEmpty
            ? current.availablePackages.first
            : null);
  }

  Future<void> _fetchPrice() async {
    try {
      final offerings = await Purchases.getOfferings();
      final price = _lifetimePackage(offerings)?.storeProduct.priceString;
      if (price != null && price != _priceString) {
        _priceString = price;
        notifyListeners();
      }
    } catch (e, st) {
      debugPrint('[Premium] getOfferings failed: $e');
      unawaited(Sentry.captureException(e, stackTrace: st));
    }
  }

  /// Lance l'achat. Retourne `false` si l'utilisateur annule,
  /// lève une exception pour toute autre erreur (affichée dans le paywall).
  Future<bool> purchase() async {
    try {
      final offerings = await Purchases.getOfferings();
      final package = _lifetimePackage(offerings);
      if (package == null) {
        // Avant : retour silencieux de false → le bouton ne faisait rien.
        throw StateError(
          'No purchasable package: current offering is '
          '${offerings.current == null ? 'missing' : 'empty'} in RevenueCat',
        );
      }
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _isPremium = result.customerInfo.entitlements.active.containsKey(
        _entitlement,
      );
      notifyListeners();
      if (!_isPremium) {
        throw StateError(
          'Purchase succeeded but entitlement "$_entitlement" is not active',
        );
      }
      return true;
    } on PlatformException catch (e, st) {
      // purchases_flutter lève des PlatformException, pas des
      // PurchasesErrorCode : il faut passer par PurchasesErrorHelper.
      final code = PurchasesErrorHelper.getErrorCode(e);
      debugPrint('[Premium] purchase failed: $code ${e.message}');
      if (code == PurchasesErrorCode.purchaseCancelledError) return false;
      unawaited(
        Sentry.captureException(
          e,
          stackTrace: st,
          withScope: (scope) async {
            await scope.setTag('purchases.error_code', code.name);
            await scope.setContexts('purchases', {
              'code': e.code,
              'message': e.message,
              'details': e.details?.toString(),
            });
          },
        ),
      );
      rethrow;
    } on StateError catch (e, st) {
      unawaited(Sentry.captureException(e, stackTrace: st));
      rethrow;
    }
  }

  void debugSetPremium(bool value) {
    assert(kDebugMode, 'debugSetPremium is only available in debug mode');
    _debugOverride = value;
    notifyListeners();
  }

  Future<bool> restore() async {
    try {
      final info = await Purchases.restorePurchases();
      _isPremium = info.entitlements.active.containsKey(_entitlement);
      notifyListeners();
      return _isPremium;
    } catch (_) {
      return false;
    }
  }
}
