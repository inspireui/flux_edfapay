# flux_edfapay_native

Android implementation of [`flux_edfapay_interface`](../flux_edfapay_interface)
backed by the official [`edfapay_softpos_sdk`](https://pub.dev/packages/edfapay_softpos_sdk).

EdfaPay SoftPOS is currently **Android-only** (iOS support is planned by the
SDK vendor). On other platforms this plugin reports `isPlatformSupported = false`
and falls through to the no-op default.

## What it does

- Registers `FluxEdfapayNative` as the active `EdfaPayPlatform` implementation
  (auto-registered via `dartPluginClass` in `pubspec.yaml`).
- Bridges `EdfaPayConfig` from the host app into the SDK:
  - `token` → `EdfaPayCredentials.withToken(...)` (only auth method supported)
  - `environment` → `Env.SANDBOX` / `STAGING` / `DEVELOPMENT` / `PRODUCTION`
  - `partnerConfig`, `primaryColor`, `enableLogs`, `autoBindTerminal`
- Implements `ensureInitialized(...)` and `purchase(...)`.

## Usage

The host app does not call this package directly. Add it to the root
`pubspec.yaml` and use the [`flux_edfapay_interface`](../flux_edfapay_interface)
APIs:

```yaml
dependencies:
  flux_edfapay_interface:
    path: packages/flux_edfapay/flux_edfapay_interface
  flux_edfapay_native:
    path: packages/flux_edfapay/flux_edfapay_native
```

```dart
import 'package:flux_edfapay_interface/flux_edfapay_interface.dart';

final config = EdfaPayConfig.fromMap(kEdfaPayConfig);
await EdfaPayPlatform.instance.ensureInitialized(config);

final result = await EdfaPayPlatform.instance.purchase(
  amount: 12.34,
  orderId: 'ORDER-123',
);
```

Configuration source of truth is `edfaPayConfig` in `lib/env.dart`.

## Android partner repo credentials

The underlying `edfapay_softpos_sdk` resolves native artifacts from EdfaPay's
private Maven repo. Credentials must be available **before** the SDK's Gradle
project is evaluated, so they are hard-coded in the host app's
`android/settings.gradle` (using EdfaPay's public shared consumer credentials,
per their docs). A wrapper Flutter plugin cannot reliably inject these
credentials in time due to Gradle evaluation order.

## Notes

- Only Android is supported today.
- Only token-based auth is supported (email/password flow was removed).
- The host app may still need: Android SDK level alignment, signing/flavors,
  and packaging excludes for transitive META-INF conflicts.
