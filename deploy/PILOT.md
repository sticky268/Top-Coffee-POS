# Top Coffee POS | Android pilot preparation

This review pack contains public configuration examples. Check `review.json` first. A preview has no release commit and uses deliberately unusable sample values. Never install a preview. Every pack requires a separate release decision. The manifest hashes detect accidental edits and do not authenticate the sender.

## Prepare locally

From the project root with Python 3, create a preview in a new file outside the checkout.

```sh
python3 deploy/prepare_pilot.py --preview --output ../pilot-preview.zip
```

For a candidate, start with a clean reviewed checkout. Set API_HOST to the approved bare DNS hostname and ANDROID_ID to the permanent application ID. Confirm control of the domain and check the package identity of any existing installations. Run the following only after those values are known.

```sh
python3 deploy/prepare_pilot.py --host "$API_HOST" --application-id "$ANDROID_ID" --output ../pilot-candidate.zip
```

Extract into a private review folder. Keep templates unchanged. Make private working copies elsewhere, outside Git and outside the ZIP. Never send passwords, recovery identities, tokens or signing keys with this pack.

## Staging acceptance order

1. **Platform.** Use the same revision as the manifest. Follow the repository's deploy/README.md for the Linux layout, scheduler, queue, log rotation and service identities. Review the target PHP version and FPM unit name. Bind MySQL and Redis privately. Separate application, migration, backup and recovery access. Validate runtime grants on disposable data.
2. **Server.** Copy the server environment example to the private Laravel environment. Supply a new application key only for a new installation. Preserve the original key on upgrades and restores. Fill database and Redis credentials and a separate health token. Keep debug off. Set up trusted TLS and renewal, then test Nginx and PHP-FPM configuration before activation. Verify HTTPS from a cashier device and confirm only the Laravel public directory is served.
3. **Recovery and monitoring.** Configure backup.json on the backup host and monitor.json on an independent host. Match the health token and backup prefix. Use separate upload and read-only credentials. Configure alerts.json privately on each relevant host. Keep private recovery identities off the application server. Verify writer coverage, closed-shop hour against the systemd timer, retention approval, immutable remote read-back, restore and alert delivery before enabling jobs. The backup commit must match the active release. Keep the existing release's receipt for the activation check.
4. **Business.** Use synthetic staging records. Configure required shifts, manager controls, cash-only payments and a 0% cashier discount threshold. Enroll managers in every branch. Run the following from the staged backend under the runtime identity and record each result.

```sh
php artisan pos:tenancy-check --json
php artisan pos:production-check --json
php artisan pos:business-settings-check --json
php artisan pos:operations-health --json
```

5. **Android.** Compare the ID in android/gradle.properties.example with the approved ID before privately setting POS_APPLICATION_ID for Gradle. Use the owner's existing signing identity for upgrades. Follow docs/android-release-signing.md for key.properties and certificate recovery. Compare the release version code with every deployed build. Confirm the defines file points to the intended host. From frontend, after setting PACK to the extracted candidate path and SYMBOLS to a new private directory outside Git, run the following on the authorized build machine.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --release --no-pub --obfuscate --split-debug-info="$SYMBOLS" --dart-define-from-file="$PACK/android/defines.json"
apk=build/app/outputs/flutter-apk/app-release.apk
apksigner verify --verbose --print-certs "$apk"
aapt dump badging "$apk"
aapt dump xmltree "$apk" AndroidManifest.xml
sha256sum "$apk"
```

6. **Device and rollback.** Record candidate SHA, APK hash, package, version, signing certificate fingerprint and symbol location. Reject unexpected identity, debugging, backup or cleartext traffic. Rehearse retained-data upgrade, offline restart, token revocation, branch isolation and physical receipts. Reconcile pending requests before changing endpoints or devices. Rehearse a separate-host restore and code rollback without financial down-migrations. The release script requires an existing reviewed current release and a verified off-site receipt. Initial provisioning needs its own reviewed bootstrap.

Stop on any failed check. Record evidence, operator, reviewer, recovery deputy and owner authorization in docs/pre-pilot-checklist.md before a supervised first shop. This generator never contacts a server, changes a business, signs an APK or authorizes deployment.
