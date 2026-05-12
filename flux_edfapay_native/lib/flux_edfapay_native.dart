library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:edfapay_softpos_sdk/edfapay_plugin.dart' as sdk;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flux_edfapay_interface/flux_edfapay_interface.dart';

/// Android implementation of [EdfaPayPlatform] backed by the EdfaPay
/// SoftPOS SDK. Auto-registered via Dart plugin registration when
/// `flux_edfapay_native` is added to the host pubspec.
class FluxEdfapayNative extends EdfaPayPlatform {
  FluxEdfapayNative() : super();

  static const MethodChannel _capabilities = MethodChannel(
    'com.inspireui.flux_edfapay_native/capabilities',
  );

  /// Called by the Flutter plugin registrar generated from pubspec
  /// `dartPluginClass`. Sets this implementation as the active one.
  static void registerWith() {
    EdfaPayPlatform.instance = FluxEdfapayNative();
  }

  bool _initializing = false;
  bool _isInitialized = false;
  EdfaPayConfig? _config;

  @override
  bool get isAvailable => true;

  @override
  bool get isPlatformSupported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<EdfaPayNfcStatus> checkNfcStatus() async {
    if (!isPlatformSupported) {
      return const EdfaPayNfcStatus(hasFeature: false, enabled: false);
    }
    try {
      final result = await _capabilities.invokeMapMethod<String, dynamic>(
        'checkNfcStatus',
      );
      return EdfaPayNfcStatus(
        hasFeature: result?['hasFeature'] == true,
        enabled: result?['enabled'] == true,
      );
    } catch (_) {
      return const EdfaPayNfcStatus(hasFeature: false, enabled: false);
    }
  }

  sdk.Env _envFromString(String raw) {
    switch (raw.toUpperCase()) {
      case 'PRODUCTION':
        return sdk.Env.PRODUCTION;
      case 'STAGING':
        return sdk.Env.STAGING;
      case 'DEVELOPMENT':
        return sdk.Env.DEVELOPMENT;
      case 'SANDBOX':
      default:
        return sdk.Env.SANDBOX;
    }
  }

  sdk.EdfaPayCredentials _buildCredentials(EdfaPayConfig config) {
    final env = _envFromString(config.environment);
    final token = config.token ?? '';
    return sdk.EdfaPayCredentials.withToken(environment: env, token: token);
  }

  @override
  Future<void> ensureInitialized(EdfaPayConfig config) async {
    if (!isPlatformSupported) {
      throw Exception('EdfaPay SoftPOS is only supported on Android.');
    }
    if (_isInitialized || _initializing) return;
    _initializing = true;
    _config = config;

    final completer = Completer<void>();

    try {
      final primaryColor = config.primaryColor ?? '';
      if (primaryColor.isNotEmpty) {
        sdk.EdfaPayPlugin.theme().setPrimaryColor(primaryColor);
      }

      final partnerConfig = config.partnerConfig ?? '';
      if (partnerConfig.isNotEmpty) {
        await sdk.EdfaPayPlugin.setPartnerConfig(partnerConfig);
      }

      await sdk.EdfaPayPlugin.enableLogs(config.enableLogs);

      await sdk.EdfaPayPlugin.initiate(
        credentials: _buildCredentials(config),
        onSuccess: (String? sessionId) {
          _isInitialized = true;
          if (!completer.isCompleted) completer.complete();
        },
        onTerminalBindingTask: (sdk.TerminalBindingTask task) {
          if (config.autoBindTerminal) {
            task.bind();
          }
        },
        onError: (Map<String, dynamic> error) {
          if (!completer.isCompleted) {
            completer.completeError(
              Exception(error['message']?.toString() ?? 'EdfaPay init failed'),
            );
          }
        },
      );

      await completer.future;
    } finally {
      _initializing = false;
    }
  }

  @override
  Future<EdfaPayPurchaseResult> purchase({
    required double amount,
    String? orderId,
  }) async {
    final config = _config;
    if (config == null) {
      return const EdfaPayPurchaseResult(
        success: false,
        errorMessage: 'EdfaPay not initialized. Call ensureInitialized first.',
      );
    }

    await ensureInitialized(config);

    final params = sdk.TxnParams(
      amount: amount.toStringAsFixed(2),
      orderId: orderId,
    );

    return _runTransaction(
      label: 'purchase',
      invoke:
          ({
            required onPaymentProcessComplete,
            required onCancelByUser,
            required onCardScanTimerEnd,
            required onRequestTimerEnd,
            required onError,
          }) => sdk.EdfaPayPlugin.purchase(
            txnParams: params,
            flowType: sdk.FlowType.DETAIL,
            onPaymentProcessComplete: onPaymentProcessComplete,
            onCancelByUser: onCancelByUser,
            onCardScanTimerEnd: onCardScanTimerEnd,
            onRequestTimerEnd: onRequestTimerEnd,
            onError: onError,
          ),
    );
  }

  @override
  Future<EdfaPayPurchaseResult> refund({
    required double amount,
    required String rrn,
    required DateTime transactionDate,
    String? orderId,
  }) async {
    final config = _config;
    if (config == null) {
      return const EdfaPayPurchaseResult(
        success: false,
        errorMessage: 'EdfaPay not initialized. Call ensureInitialized first.',
      );
    }

    await ensureInitialized(config);

    final params = sdk.TxnParams(
      amount: amount.toStringAsFixed(2),
      orderId: orderId,
      originalTransaction: sdk.Transaction.withRRN(rrn, transactionDate),
    );

    return _runTransaction(
      label: 'refund',
      invoke:
          ({
            required onPaymentProcessComplete,
            required onCancelByUser,
            required onCardScanTimerEnd,
            required onRequestTimerEnd,
            required onError,
          }) => sdk.EdfaPayPlugin.refund(
            txnParams: params,
            flowType: sdk.FlowType.DETAIL,
            onPaymentProcessComplete: onPaymentProcessComplete,
            onCancelByUser: onCancelByUser,
            onCardScanTimerEnd: onCardScanTimerEnd,
            onRequestTimerEnd: onRequestTimerEnd,
            onError: onError,
          ),
    );
  }

  Future<EdfaPayPurchaseResult> _runTransaction({
    required String label,
    required Future<void> Function({
      required void Function(bool, String?, Map<String, dynamic>?, bool)
      onPaymentProcessComplete,
      required void Function() onCancelByUser,
      required void Function() onCardScanTimerEnd,
      required void Function() onRequestTimerEnd,
      required void Function(Map<String, dynamic>) onError,
    })
    invoke,
  }) async {
    final completer = Completer<EdfaPayPurchaseResult>();

    void completeOnce(EdfaPayPurchaseResult result) {
      if (!completer.isCompleted) completer.complete(result);
    }

    await invoke(
      onPaymentProcessComplete:
          (
            bool status,
            String? code,
            Map<String, dynamic>? transaction,
            bool isFlowComplete,
          ) {
            if (!isFlowComplete) return;
            completeOnce(
              EdfaPayPurchaseResult(
                success: status,
                code: code,
                transaction: transaction,
              ),
            );
          },
      onCancelByUser: () {
        completeOnce(
          EdfaPayPurchaseResult(
            success: false,
            cancelled: true,
            errorMessage: 'EdfaPay $label cancelled by user',
          ),
        );
      },
      onCardScanTimerEnd: () {
        completeOnce(
          const EdfaPayPurchaseResult(
            success: false,
            errorMessage: 'Card scan timed out',
          ),
        );
      },
      onRequestTimerEnd: () {
        completeOnce(
          EdfaPayPurchaseResult(
            success: false,
            errorMessage: 'EdfaPay $label request timed out',
          ),
        );
      },
      onError: (Map<String, dynamic> error) {
        completeOnce(
          EdfaPayPurchaseResult(
            success: false,
            errorMessage:
                error['message']?.toString() ?? 'EdfaPay $label failed',
          ),
        );
      },
    );

    return completer.future;
  }
}
