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
