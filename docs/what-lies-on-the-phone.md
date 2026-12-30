# What the shopping app keeps on a phone, asks of it and lets in

For whoever changes storage, permissions, network or the store forms. The tests named here hold each line.

## Kept

| What | Where | Rule |
|---|---|---|
| Token of a signed-in customer, secret of a guest | Android Keystore, iOS Keychain, through `SessionSecrets` | `test/what_signs_somebody_in_lies_in_the_secure_store_test.dart` |
| "Remember me" | settings file | the e-mail or the telephone, never the password |
| Settings, last answers of the shop | settings file, local database | nothing that signs somebody in |

`SessionSecrets` (`lib/data/datasource/local/session_secrets.dart`) reads both secrets at the start and moves what an older release left
in the settings file. The old value goes only after the secure store gave the same one back. On a phone whose secure store does not work
both stay in the settings file and the next start tries again. What the Keychain still holds of an app that was removed signs nobody in.

The package is [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) 10, BSD 3-Clause, for Android 6 (API 23) and
iOS 12 or later; the app itself starts at API 24 and iOS 15. The management app has used it since before.

Nothing of it leaves with a backup: `allowBackup` is off, and from Android 12 `res/xml/data_extraction_rules.xml` leaves everything out
of the cloud and of a move to another phone. On iOS the secrets are bound to the phone (`first_unlock_this_device`).

## Asked for on Android

What `AndroidManifest.xml` and the packages ask for together. The data safety form of the store is filled in from this list, and
`test/the_store_build_asks_for_what_is_written_and_no_more_test.dart` holds the build to it.

| Permission | For |
|---|---|
| `INTERNET` | the shop |
| `ACCESS_NETWORK_STATE` | the line that says the phone is offline |
| `ACCESS_WIFI_STATE` | the same |
| `WAKE_LOCK` | a push that arrives while the phone sleeps |
| `POST_NOTIFICATIONS` | notices, asked for at the start |
| `VIBRATE` | notices |
| `RECEIVE_BOOT_COMPLETED` | reminders that still wait after the phone was switched off |
| `ACCESS_COARSE_LOCATION` | the map of a delivery address, only when "where am I" is pressed |
| `ACCESS_FINE_LOCATION` | the same: a courier finds a door, not a district. The customer may give the rough place only |
| `READ_EXTERNAL_STORAGE` to 32 | a purchase that is a file, on phones that still ask for it |
| `WRITE_EXTERNAL_STORAGE` to 29 | the same |

No part of the app is open to other apps but its start and the way back from the browser of a Facebook sign-in.

## Asked for on iOS

| Text | For |
|---|---|
| `NSCameraUsageDescription` | a photograph for a review, a talk or the profile |
| `NSPhotoLibraryUsageDescription` | the same, from the album |
| `NSLocationWhenInUseUsageDescription` | the map of a delivery address, only while the app is used |
| `NSUserTrackingUsageDescription` | measuring for Meta, only after the customer said yes in the app itself, and only in a shop that has it on |

`ios/Runner/PrivacyInfo.xcprivacy` says what the app collects and why, as the privacy form of the store does; whoever makes the app collect
something new writes it there too.

## Measured for advertising

Nothing goes to Meta until the shop has it on for the platform and the event (`meta_app_tracking` of the config) and the customer said yes,
or lives in a country whose rule lets it go on until a no (`privacy_consent`). What the SDK does by itself and the identifier for
advertising are off in the manifest and in `Info.plist` and follow the yes and the no (`lib/services/meta_tracking_service.dart`). The answer
and its day lie in the settings of the phone (`lib/features/privacy/privacy_consent.dart`) and go with every request to the shop.

A shop that switches it on names Meta in the privacy forms of both stores and in `PrivacyInfo.xcprivacy` (`NSPrivacyTracking`, and what is
collected for `ThirdPartyAdvertising`), and writes its own Meta numbers into `strings.xml` and `Info.plist`: the ones here are nobody's.

## Let in

A build of the store speaks https only: `res/xml/network_security_config.xml` on Android, no exception in `Info.plist` on iOS, and
`onlyHttps` (`lib/helper/only_https.dart`) for a picture, a film or a file the shop still has written down with http. A server on a
developer's table works in a debug build, which has a network file of its own under `android/app/src/debug`, and on iOS through
`NSAllowsLocalNetworking`. The web pages inside the app can be looked into from a computer in a debug build only.
