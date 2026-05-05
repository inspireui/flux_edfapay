# flux_edfapay

EdfaPay SoftPOS (Tap-on-Phone) integration for FluxStore, split into a
federated plugin layout:

| Package | Role |
| --- | --- |
| [`flux_edfapay_interface`](flux_edfapay_interface) | Platform-agnostic contract (`EdfaPayPlatform`, `EdfaPayConfig`, `EdfaPayPurchaseResult`). Includes a no-op default so the host app compiles without any implementation. |
| [`flux_edfapay_native`](flux_edfapay_native) | Android implementation backed by `edfapay_softpos_sdk`. Auto-registers as `EdfaPayPlatform.instance` via `dartPluginClass`. |

EdfaPay SoftPOS is **Android-only** (iOS support is planned by the SDK vendor).
On other platforms the no-op default is used and `isPlatformSupported` is
`false`.

## Wiring

Add both packages to the host app `pubspec.yaml`:

```yaml
dependencies:
  flux_edfapay_interface:
    path: packages/flux_edfapay/flux_edfapay_interface
  flux_edfapay_native:
    path: packages/flux_edfapay/flux_edfapay_native
```

To exclude EdfaPay from a build, drop `flux_edfapay_native` — the host app
still compiles because the interface ships a no-op fallback.

## Usage

Configuration is read from `edfaPayConfig` in `lib/env.dart`. Only token-based
auth is supported.

```dart
import 'package:flux_edfapay_interface/flux_edfapay_interface.dart';

final config = EdfaPayConfig.fromMap(kEdfaPayConfig);
await EdfaPayPlatform.instance.ensureInitialized(config);

final result = await EdfaPayPlatform.instance.purchase(
  amount: 12.34,
  orderId: 'ORDER-123',
);
if (result.success) {
  // result.transactionId, result.transaction
} else if (result.cancelled) {
  // user cancelled
} else {
  // result.errorMessage
}
```

## Android partner repo credentials

The underlying `edfapay_softpos_sdk` resolves native artifacts from EdfaPay's
private Maven repo. Credentials must be available **before** the SDK's Gradle
project is evaluated, so they are hard-coded in the host app's
`android/settings.gradle` (using EdfaPay's public shared consumer credentials,
per their docs). A wrapper Flutter plugin cannot reliably inject these
credentials in time due to Gradle evaluation order.

## See also

- Host config: `edfaPayConfig` in `lib/env.dart`
- Host integration point: `lib/modules/native_payment/edfapay/services.dart`
- EdfaPay SoftPOS docs: https://guides.edfapay.com/docs/softpos-sdk
