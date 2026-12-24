# Testo preparato per la issue #1453

La versione pubblicata manualmente è consultabile su GitHub. [Commento pubblicato](https://github.com/stratumauth/app/issues/1453#issuecomment-8031427246).

Thanks for reporting this. I found a reproducible cause for the same symptom in Stratum 1.7.0 on a Sony Xperia XZ Premium running stock Android 9 (API 28). The Huawei case may have a different cause.

With a fingerprint enrolled and a password-protected test database, **Settings → Security → Biometric unlock** was greyed out. The GitHub builds use AndroidX Biometric 1.1.0 with Core 1.17.0 in Stratum 1.6.2 and Core 1.19.1 in 1.7.0. On this API 28 path, Core’s stubbed `FingerprintManagerCompat` makes `canAuthenticate(BIOMETRIC_STRONG)` return `BIOMETRIC_STATUS_UNKNOWN` (−1).

In an A/B test on the same Sony, the control logged −1. With the six `FingerprintManagerCompat` classes from Core 1.20.0, the test build logged 0, one completed encryption and two completed decryptions. The backport kept `BIOMETRIC_STRONG`, `CryptoObject` and the Keystore policy unchanged. See [AndroidX 543076354](https://issuetracker.google.com/issues/543076354) and [the fix](https://github.com/androidx/androidx/commit/6c7fe2c599c86cf1fe5bb451d7358c4873dcd322).

Could we test an official `Xamarin.AndroidX.Core` update once available? NuGet listed 1.19.1 as latest on 24 December 2026. In a local SDK 37 Release build of the backport, R8 stripped all four callbacks from `FingerprintManagerCompat$Api23Impl$1`. A targeted keep rule retained them. Please check the final DEX and test the legacy path on API 24–27 before shipping.
