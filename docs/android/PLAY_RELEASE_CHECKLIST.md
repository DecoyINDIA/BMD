# Release checklist: Google Play and the Xolver site

Run this for every Android release after 1.2.4. Tick items in a copy of this file or in the release issue, not here.
Build and signing steps are in [BUILD_AND_RELEASE.md](BUILD_AND_RELEASE.md); the first-publication kit is in
[PUBLICATION.md](PUBLICATION.md); the Xolver rules for desktop and extension releases are in
[../website-cutover.md](../website-cutover.md).

## 1. Before the build

- [ ] Raise `versionCode` (it must be higher than the last uploaded one) and `versionName` in `android/app/build.gradle.kts`.
- [ ] Add the native debug symbols setting (`debugSymbolLevel`) so the bundle ships with a symbols file. Planned in
      [ROADMAP.md](../../ROADMAP.md); 1.2.4 shipped without it.
- [ ] If the manifest changed, re-read the permissions and foreground-service types. A new permission or a new service
      type needs a new Play declaration and a new demonstration video (see section 3).
- [ ] CHANGELOG and ROADMAP updated; user-visible text through `crate::i18n` (project rules).

## 2. Build and verify

- [ ] Build the signed bundle with the upload key supplied through the `BMD_ANDROID_*` environment variables (never in
      chat or in the repository). Do not start a second build while another one is running.
- [ ] Record the SHA-256 of the AAB and the signed APK, and check them against the release manifest.
- [ ] `apksigner verify --print-certs` shows the same upload certificate as the previous release.
- [ ] Installed APK reports the expected `versionName` and `versionCode`; package is `com.blackmarlin.downloader`.
- [ ] Minified-release checks, device matrix (including a 16 KiB-page image) and lint gates pass, as in BUILD_AND_RELEASE.md.
- [ ] Keep the unstripped native libraries or symbols file of this exact build.

## 3. Play Console

- [ ] Test and release, Closed testing track (or Production once granted): Create new release, upload the AAB.
      The upload tool in the Console cannot take files over 10 MB through automation, so drag the file in by hand.
- [ ] Release name and release notes in plain words, true to the build (no features the build does not have).
- [ ] Upload the symbols file with the release (if produced).
- [ ] Preview and confirm: no errors. Warnings read and understood.
- [ ] App content still true for this build: Data safety answers, the foreground-service declaration (task types, video
      link still shows the current behaviour), content rating, target audience, ads, privacy policy URL.
- [ ] If sources, network use or storage of data changed, update the privacy policy page and the Data safety form first.
- [ ] Store listing: description matches the real features; screenshots re-captured from this build if the screen
      design changed (real captures only, 1080x1920, no personal data); icon and feature graphic unchanged or replaced.
- [ ] Countries and regions set for the track; testers or the production rollout set.
- [ ] Send the release for review (the maintainer decides; Claude asks before this click).
- [ ] After approval: install from Play on a clean phone, start a download, check the notification and the saved file.
- [ ] Updates after the first release can use a staged rollout; watch Android vitals (crashes, ANRs) before widening it.

## 4. Xolver site (the public page)

The Xolver pages are updated by hand after the GitHub release. See [website-cutover.md](../website-cutover.md).

- [ ] The GitHub release exists with its installers and `SHA256SUMS.txt`; open the links.
- [ ] Update the [product page](https://xolver.in/products/bmd/) and the
      [downloads page](https://xolver.in/downloads/?product=bmd): displayed version, release notes, download links.
- [ ] Verify the `#downloads`, `#help`, `#install`, `#browser-integration` and `#troubleshooting` targets still work.
- [ ] Open the installer selector and check each link points to the new release; check the SHA-256 manifest link.
- [ ] Decide whether the Xolver pages should link to the Google Play listing once it is public, and whether the
      Android text there matches the store listing (website-cutover.md says the Android listing was outside that cutover).
- [ ] If the store listing, privacy page or support email changed, make the Xolver page agree.

## 5. After release

- [ ] ROADMAP item moved to done; keep statuses true.
- [ ] Note any Play review feedback or policy emails and answer them from the maintainer's account.
- [ ] Open issues for anything the release checks turned up.
