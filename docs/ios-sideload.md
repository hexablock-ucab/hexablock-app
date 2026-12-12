# Install the app on an iPhone from Windows

This guide installs the real iOS app on your own iPhone without a Mac. GitHub builds the app on a macOS runner without signing it, and [Sideloadly](https://sideloadly.io) signs it with your Apple ID and installs it from Windows.

It is a tool for development: checking the look, the animations and the sound on a real phone. For a quick look at a change, use the [web preview](../README.md#preview-on-your-phone-windows-no-mac) instead; it takes seconds, and this takes about fifteen minutes.

## 1. Get the IPA

The workflow [`ios-unsigned.yml`](../.github/workflows/ios-unsigned.yml) builds `HexaBlock-unsigned.ipa`. It runs on every tag `v*`, and by hand:

```powershell
gh workflow run ios-unsigned.yml --ref <your-branch>
gh run list --workflow ios-unsigned.yml --limit 1   # note the run id
gh run download <run-id> -n HexaBlock-unsigned-ipa
```

The same is possible on the web: *Actions > iOS unsigned IPA > Run workflow*, then download the artifact of the run and unzip it. GitHub offers the *Run workflow* button only once the workflow file is on `main`.

The workflow builds the app with the address of the deployed API, `https://hexablock-api-200z.onrender.com/api/v1` (`--dart-define=API_BASE_URL=…`), so the accounts, the synchronization and the rankings work on the phone. If the API moves, change the address in the workflow. The games do not need it.

## 2. Prepare the PC (once)

1. Install iTunes and iCloud from **Apple's own installers**, not from the Microsoft Store. If the Store versions are installed, uninstall them first; Sideloadly cannot use them.
2. Install Sideloadly from <https://sideloadly.io>. Download it from that site only.

Sideloadly asks for an Apple ID and its password to request a signing certificate from Apple. A free Apple ID is enough. Consider a separate Apple ID used only for this, so a third-party tool never holds your personal account.

## 3. Install

1. Connect the iPhone with a cable, unlock it and tap **Trust This Computer**.
2. Open Sideloadly, check that it shows your iPhone, drag `HexaBlock-unsigned.ipa` into it, type the Apple ID and press **Start**.
3. On the iPhone, turn on **Developer Mode**: *Settings > Privacy & Security > Developer Mode* (iOS 16 or newer). The phone restarts and asks you to confirm. The option may appear only after the first installation attempt.
4. Trust your certificate: *Settings > General > VPN & Device Management*, tap your Apple ID under *Developer App* and tap **Trust**. The phone needs internet for this step.
5. Open HexaBlock.

## Limits of a free Apple ID

| Limit | What it means |
|---|---|
| The signature lasts **7 days** | The app stops opening. Install it again with the same Apple ID: the progress stays, as long as you do not delete the app first. |
| At most **3** sideloaded apps on one iPhone | Delete another sideloaded app to make room. |
| Apple limits how many new app identifiers an account registers per week | Reinstall with the same Apple ID and settings instead of creating new identifiers. |

Never commit an Apple ID, a signing team or a provisioning profile. The repository keeps no `DEVELOPMENT_TEAM` in `project.pbxproj`.

## What changes for the professor's iPhone

**Nothing, unless the team decides otherwise.** [ADR-0008](adr/0008-ios-install-from-a-mac.md) installs the app on the professor's phone from a team member's Mac, and requirement C-30 names two ways: TestFlight, or a direct installation from a Mac. Sideloading from Windows is neither.

If no Mac is available in the week of the defense, this guide would still put the app on that phone, with these differences from the Mac route: the professor's iPhone must be connected to the team's PC, Developer Mode must be turned on (with a restart) and the certificate trusted on it, and the app takes one of its three sideload slots for 7 days. Using it for the delivery needs a team decision that amends ADR-0008.
