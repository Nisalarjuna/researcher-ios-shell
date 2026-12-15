# Researcher iOS Shell

Lightweight SwiftUI + `WKWebView` iOS shell for `https://researcher.tail477da1.ts.net`.

## Features
- Full-screen `WKWebView` with safe-area insets
- Pull-to-refresh and native back/forward edge swipe
- Persistent login cookies (`WKWebsiteDataStore.default()`)
- Soft-white launch splash and dynamic light/dark mode matching the web toggle
- External links open in Safari; offline / Tailscale-off screen with Retry

## Build Unsigned IPA (No Paid Apple Account)
GitHub Actions builds `ResearcherShell-unsigned.ipa` automatically on `macos-15` using `CODE_SIGNING_ALLOWED=NO`.
Download the `ResearcherShell-unsigned-ipa` artifact from the latest green **Build Unsigned IPA** workflow run.

## Install on iPhone (SideStore / AltStore Free Apple ID)
1. Ensure **Tailscale** is installed and connected on your iPhone.
2. Download `ResearcherShell-unsigned-ipa.zip` from GitHub Actions Artifacts and unzip `ResearcherShell-unsigned.ipa`.
3. Open **SideStore** or **AltStore** on your iPhone, tap `+`, and select `ResearcherShell-unsigned.ipa`.
4. Sign with your free Apple ID (`Settings -> General -> VPN & Device Management` to trust the developer profile if first install).
5. **7-day refresh note:** Free Apple ID signatures expire every **7 days**. Keep SideStore/AltStore background refresh enabled (or open SideStore once a week on Wi-Fi) to auto-refresh before expiry.
