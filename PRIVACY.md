# Privacy

Last updated: 2026-12-11

Happy Discjockey is a local music studio. It has no account, no ads, no analytics and no telemetry. Your songs, recordings, samples and settings stay on your device.

## What the app stores

- **Songs, samples, recordings, exports and settings** are kept in the app's user folder: `Documents/Happy Discjockey` on the desktop, the app's own folder on Android and iOS, and browser storage in the web build. This is the data you see in SONGS, My Samples and SETTINGS.
- **Plugin settings** are saved with the song. Third-party plugins may store their own state in their own folders; their privacy policy applies to them.
- **Recently opened songs and window state** are kept locally so the app can reopen where you left off.
- **Recordings** use the microphone only while you are recording. The audio is written to your project or sample folder, not uploaded.

The project does not operate a server that receives your songs or settings.

## Network requests

The app makes a network request only for these features:

- **Update check.** Main menu → UPDATES reads the latest release from GitHub (github.com). It runs at most every six hours unless you turn off `Check for updates automatically`. GitHub receives the request, including your IP address, as it would from any web request; the app sends no account, song or usage data. A desktop update is downloaded from GitHub and checked against the release's SHA-256 before it is installed.
- **Sound library.** When you choose to install or update the sound library, the app downloads the archive from the project's GitHub releases. The base Android app and the `-no-sounds` builds ask first.
- **The web demo.** The page and its files come from the static host that serves them. The host may log requests as any web server does. Songs you make in the web demo are stored in your browser's storage for that site.
- **Third-party plugins.** VST2, VST3 and CLAP plugins run on your computer and may access the network themselves. They are separate software; check their own privacy policies.
- **Local MCP control.** The optional local music-assistant bridge listens on your machine for a local assistant. It is off unless you enable it and is not a cloud service.

The download page has no cookies, no JavaScript and no analytics. The hosting provider may keep standard access logs.

## What the project does not collect

- No account, email address or profile.
- No usage analytics, crash reports, advertising identifiers or device fingerprint.
- No upload of your songs, samples, recordings, plugin state or settings.
- No sale or sharing of personal data.

Store versions of the app are also subject to the store's own privacy terms for the store client, payments and installs. Happy Discjockey itself makes the same local-first choices there.

## Children

The app has no accounts, ads or data collection. It does not knowingly collect personal information from anyone, including children.

## Changes

If this policy changes, the new version will be committed with a new date and noted in [CHANGELOG.md](CHANGELOG.md). The policy covers the app, the web demo and the static download page.

## Contact

For a privacy question, open an issue in the repository. For a security problem, use GitHub's private vulnerability reporting instead of a public issue.
