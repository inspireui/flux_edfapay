library;

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Result of an EdfaPay SoftPOS purchase attempt.
class EdfaPayPurchaseResult {
  const EdfaPayPurchaseResult({
    required this.success,
    this.code,
    this.transaction,
    this.errorMessage,
    this.cancelled = false,
  });

  final bool success;
  final bool cancelled;
  final String? code;
  final Map<String, dynamic>? transaction;
  final String? errorMessage;

  String? get transactionId =>
      transaction?['rrn']?.toString() ??
      transaction?['transactionId']?.toString() ??
      transaction?['id']?.toString();
}

/// Configuration passed from the host app to the EdfaPay implementation.
class EdfaPayConfig {
  const EdfaPayConfig({
    this.token,
    this.environment = 'SANDBOX',
    this.partnerConfig,
    this.primaryColor,
    this.autoBindTerminal = true,
    this.enableLogs = false,
  });

  final String? token;
  final String environment;
  final String? partnerConfig;
  final String? primaryColor;
  final bool autoBindTerminal;
  final bool enableLogs;

  factory EdfaPayConfig.fromMap(Map config) {
    return EdfaPayConfig(
      token: config['token']?.toString(),
      environment: (config['environment'] ?? 'SANDBOX').toString(),
      partnerConfig: config['partnerConfig']?.toString(),
      primaryColor: config['primaryColor']?.toString(),
      autoBindTerminal: config['autoBindTerminal'] != false,
      enableLogs: config['enableLogs'] == true,
    );
  }
}

/// NFC capability of the host device.
class EdfaPayNfcStatus {
  const EdfaPayNfcStatus({required this.hasFeature, required this.enabled});

  final bool hasFeature;
  final bool enabled;

  bool get ready => hasFeature && enabled;
}

/// The interface that implementations of EdfaPay SoftPOS must implement.
///
/// Platform implementations should `extend` this class. The default instance
/// is a no-op so the host app compiles even when no implementation package
/// is installed.
abstract class EdfaPayPlatform extends PlatformInterface {
  EdfaPayPlatform() : super(token: _token);

  static final Object _token = Object();

  static EdfaPayPlatform _instance = _NoopEdfaPay();

  /// Currently registered platform implementation.
  static EdfaPayPlatform get instance => _instance;

  static set instance(EdfaPayPlatform value) {
    PlatformInterface.verifyToken(value, _token);
    _instance = value;
  }

  /// Whether a real EdfaPay implementation is bundled in this build.
  bool get isAvailable => false;

  /// Whether the current platform supports EdfaPay SoftPOS (Android only).
  bool get isPlatformSupported => false;

  /// Initialize the SDK with the provided configuration.
  Future<void> ensureInitialized(EdfaPayConfig config) async {
    throw UnimplementedError('ensureInitialized() is not implemented.');
  }

  /// Run a purchase transaction.
  Future<EdfaPayPurchaseResult> purchase({
    required double amount,
    String? orderId,
  }) async {
    return const EdfaPayPurchaseResult(
      success: false,
      errorMessage: 'EdfaPay SoftPOS is not enabled in this build.',
    );
  }

  /// Refund a previously completed purchase. Requires the customer to tap
  /// the original card/device again on the same SoftPOS terminal.
  ///
  /// [rrn] and [transactionDate] identify the original purchase and must
  /// be obtained from the [EdfaPayPurchaseResult] returned by [purchase].
  Future<EdfaPayPurchaseResult> refund({
    required double amount,
    required String rrn,
    required DateTime transactionDate,
    String? orderId,
  }) async {
    return const EdfaPayPurchaseResult(
      success: false,
      errorMessage: 'EdfaPay SoftPOS is not enabled in this build.',
    );
  }

  /// Reports whether the device has an NFC adapter and whether it is enabled.
  /// Used to short-circuit before reaching the SDK's scan screen, which
  /// crashes with NPE when NFC is unavailable.
  Future<EdfaPayNfcStatus> checkNfcStatus() async {
    return const EdfaPayNfcStatus(hasFeature: false, enabled: false);
  }
}

class _NoopEdfaPay extends EdfaPayPlatform {
  _NoopEdfaPay() : super();
}
