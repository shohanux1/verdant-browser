# Manual test checklist

Run on a physical iPhone where noted. Check each box and note the iOS version and device.

## Browsing
- [ ] Type `example.com` → opens `https://example.com`. Type `hello world` → search results (DuckDuckGo by default).
- [ ] Type `http://neverssl.com` → loads over http (explicitly typed).
- [ ] Redirects: `httpbin.org/redirect/3` ends on `/get`.
- [ ] Back / forward buttons and edge-swipe gestures work; buttons disable correctly.
- [ ] Pull to refresh reloads; reload button becomes stop while loading.
- [ ] Progress line appears under the address pill and fades out at 100%.
- [ ] `target=_blank` link opens in the same view.
- [ ] `tel:`, `mailto:` and App Store links open the right app (device).

## Dialogs, auth and uploads
- [ ] JS `alert`, `confirm` (OK and Cancel) and `prompt` (with default text) show system alerts and return correct values.
- [ ] HTTP auth: `httpbin.org/basic-auth/user/pass` → sheet shows host; wrong password shows "Incorrect…"; `user`/`pass` signs in; Cancel and swipe-down both dismiss cleanly.
- [ ] File upload (`<input type=file>`): photo library and camera (device) both work.

## Persistence
- [ ] Log in to a site, force-quit, relaunch → still logged in (cookies persist).
- [ ] "Reopen Last Page" restores the last page; "Start on Homepage" opens the homepage/start page.
- [ ] Favorites add / edit / remove survive relaunch.

## Video and orientation (device)
- [ ] HTML5 video plays inline; fullscreen works.
- [ ] Orientation preference Portrait: video fullscreen still rotates to landscape; exiting restores portrait.
- [ ] Direct `.mp4` link opens the native player; Done closes it and audio stops.
- [ ] Picture in Picture works from the native player.

## Lifecycle and network
- [ ] Background/foreground keeps the page; audio from a page continues as WebKit allows.
- [ ] Airplane mode → load a page → offline screen. Disable airplane mode → page reloads automatically.
- [ ] Timeout, unknown host and bad certificate (`expired.badssl.com`) show their own messages.

## Settings
- [ ] Theme Light / Dark / System changes app chrome, sheets and alerts; websites keep the system appearance.
- [ ] JavaScript off → next page load runs without JS. Desktop site toggle reloads in desktop mode.
- [ ] Hide toolbar on scroll and Always Immersive behave as described (status bar hidden in Always Immersive).
- [ ] Clear Website Data clears each selected type (check login state and Recent list).
- [ ] Block Trackers is OFF by default; turning it on reloads the page.

## Accessibility
- [ ] VoiceOver labels on all toolbar buttons and sheets.
- [ ] Largest Dynamic Type sizes remain usable.
- [ ] Reduce Motion replaces slides and springs with fades.

## Memory (device, Debug build)
Turn on **Settings → Developer → Memory Overlay** for a live footprint readout.
- [ ] Note the baseline footprint on the start page right after launch.
- [ ] Open 20 heavy sites in a row (news, YouTube, maps, shopping). Return to Home and wait 10 s.
- [ ] Play a video, enter and exit fullscreen 5 times; also open and close a direct `.mp4` 5 times.
- [ ] Background and foreground the app 10 times.
- [ ] Open Xcode **Debug Memory Graph**: exactly one `WKWebView`, zero `PlayerModel`/`AVPlayer` after the player is closed, no leaked `WebViewStore`, `NavigationHandler` or `UIHandler`.
- [ ] Footprint returns to near the baseline (allow for WebKit caches). The overlay shows only the app process; WebContent memory appears in Instruments under the WebKit processes.
- [ ] Instruments **Leaks** during the run: no leaks attributed to Verdant code.
- [ ] Instruments **Allocations** (mark generations between runs): no steady growth across repeated cycles.
- [ ] Simulate a memory warning (Simulator → Debug → Simulate Memory Warning): favicons reload afterwards and the app stays responsive.
