# Verdant

A fast, minimal iOS browser built with SwiftUI and WKWebView. Dark-first UI, immersive
fullscreen browsing, solid video support, and no third-party dependencies.

## Requirements

- Xcode 15.3 or later (built and tested with Xcode 26.4)
- iOS 16.4 or later (needed for `isElementFullscreenEnabled` and `isInspectable`)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to generate the project

## Generate and run

```sh
brew install xcodegen
xcodegen                     # creates Verdant.xcodeproj from project.yml
open Verdant.xcodeproj
```

Pick the **Verdant** scheme and an iPhone simulator, then Run (⌘R). Tests: ⌘U, or

```sh
xcodebuild -project Verdant.xcodeproj -scheme Verdant \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build test
```

The `.xcodeproj` is generated, so edit `project.yml` (not the project) for build settings,
and run `xcodegen` again after adding or removing files.

## Running on a physical iPhone

1. Connect the iPhone and trust the Mac.
2. On the iPhone: **Settings → Privacy & Security → Developer Mode → On** (restart when asked).
3. In Xcode select the **Verdant** target → **Signing & Capabilities** → choose your **Team**.
   If the bundle ID `com.yourname.verdant` is taken, change it in `project.yml` and rerun `xcodegen`.
4. Select your iPhone as the run destination and press Run.

- **Free Apple ID:** the app runs for **7 days**, then must be reinstalled from Xcode.
- **Paid Apple Developer Program:** provisioning lasts **1 year**.
- First launch may require **Settings → General → VPN & Device Management** → trust your developer certificate.

## Project layout

```
App/                 App entry point, AppDelegate (orientation lock)
Core/Design/         Design tokens (colors, spacing, type, motion), shared components
Core/WebView/        WebViewStore, delegates, configuration, content blocker, data cleaner
Core/Utilities/      URL resolution, orientation, network, favicons, image cache, memory
Core/Storage/        Favorites and history (JSON files in Application Support)
Features/            Browser, Home, Settings and Media screens
Resources/           Info.plist, privacy manifest, assets
Tests/               Unit tests
```

## Memory design

- One WKWebView, created on the first navigation (none while only Home is shown).
- Load progress lives in its own small observable, throttled to 10 updates per second.
- History (max 500) and favorites are JSON files written off the main thread.
- Favicons are downsampled with ImageIO and cached in a 5 MB `NSCache`.
- Memory warnings purge caches. A crashed web process reloads only when its page is visible.
- DEBUG builds: Settings → Developer → Memory Overlay, and `deinit` logs (category `lifecycle`).

## Known limitations

- Single page view (no tabs). `target=_blank` and `window.open` load in the same view, so
  sites that rely on a popup window reference (some OAuth flows) may not complete.
- Downloads aren't supported; unsupported file types show an error.
- Autoplay changes apply on the next launch, because WebKit reads that setting when the web view is created.
- Clearing history doesn't clear the current page's back/forward list until the next launch.
- Web content follows the system appearance; the in-app theme styles only Verdant's interface.
  A system appearance change is picked up when the app next becomes active.
- Some sites (e.g. Google sign-in) block embedded web views by policy; Verdant doesn't work around that.
- Tracker blocking is a small built-in list, off by default.
