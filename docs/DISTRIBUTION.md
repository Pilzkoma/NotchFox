# Distributing NotchFox

NotchFox ships outside the Mac App Store: it uses the private MediaRemote framework, and the GPL-3.0 doesn't
fit the App Store terms. Downloads are a notarized DMG on GitHub Releases; updates come through Sparkle.

## One-time setup

1. **Developer ID certificate.** Xcode > Settings > Accounts > your team > Manage Certificates > `+` >
   "Developer ID Application".
2. **Notary credentials** (app-specific password from account.apple.com > Sign-In and Security):
   `xcrun notarytool store-credentials notchfox --apple-id <apple id> --team-id ZMJD3QF9J5`
3. **Sparkle key.** Run `generate_keys` from Sparkle (Xcode: the Sparkle package's `bin/` folder in DerivedData,
   or download the Sparkle release from GitHub). It stores the private key in your keychain and prints the
   public key. Then:
   - Info.plist: `SUFeedURL` = `https://raw.githubusercontent.com/Pilzkoma/NotchFox/main/updater/appcast.xml`,
     `SUPublicEDKey` = the printed key.
   - `boringNotchApp.swift`: `startingUpdater: true`.

   Keep the private key safe (export with `generate_keys -x`): without it, existing installs can't be updated.

## Every release

1. Raise the version (target NotchFox > General > Version and Build). Sparkle compares the **build number**: it must
   be higher than in every build anyone has installed.
2. Product > Archive > Distribute App > **Direct Distribution** > Export. Xcode signs with Developer ID and
   notarizes the app.
3. `scripts/release.sh /path/to/NotchFox.app` builds, signs, notarizes and staples the DMG and updates the appcast.
4. `gh release create v<version> dist/NotchFox-<version>.dmg`, then commit and push `updater/appcast.xml`.

## License duties (GPL-3.0)

- The repository stays public and every release is tagged and pushed **before** the build is shared, so its source is
  available. The DMG contains LICENSE and THIRD_PARTY_LICENSES (`scripts/release.sh`).
- Keep LICENSE, THIRD_PARTY_LICENSES and the upstream copyright notices.
- After an upstream merge, re-sign `mediaremote-adapter/MediaRemoteAdapterTestClient` (see CLAUDE.md).
