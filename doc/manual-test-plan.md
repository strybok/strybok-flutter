# Manual device test plan

Automated tests cover the SDKs and the Flutter example app with simulated links. Whether iOS and Android
really hand a link to the app can only be checked on devices, with a real domain and real signing
identities.

> **Results: not executed yet.** No public domain, Apple Team or Play signing key was available
> when the SDKs were written. Do not treat the device behaviour as confirmed until the table
> below is filled in.

## Build checks done so far (2026-11-11, macOS, Flutter 3.44.0)

| Check                                                                            | Result                                                                                                                                                                                                                                                                                                                                                                                                           |
| -------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `flutter build apk --debug` for the Flutter example app (`example/`) | Passed. The built manifest contains the `autoVerify` intent filter and `flutter_deeplinking_enabled=false`.                                                                                                                                                                                                                                                                                                      |
| `flutter build ios --simulator --debug`                                          | **Failed** in Flutter's own "Prepare Flutter Framework" step (`Flutter.framework … does not contain architectures "arm64 x86_64"`). A freshly generated, unmodified `flutter create` app fails identically on this machine (Xcode 27.0), so this is a toolchain incompatibility, not project code. The iOS project has therefore **not been compiled yet**; retry with a Flutter release that supports Xcode 27. |

## Preconditions

- A reachable Strybok API with wildcard DNS/TLS for the links base domain.
- An application with real `iosTeamId`/`iosBundleId` and `androidPackageName`/fingerprints.
- The Flutter example app (`example/`) with that hostname in `AndroidManifest.xml`,
  `Runner.entitlements` and `--dart-define=STRYBOK_HOST=… --dart-define=STRYBOK_API=…`;
  bundle/application IDs changed to yours.
- A link `https://<hostname>/<slug>` with `routePath` `/invite/<code>`.
- Both association files return 200 JSON; `adb shell pm get-app-links` shows `verified`.

Tap links from Notes/Messages (not the browser address bar).

## Scenarios

| #   | Scenario                                                | Expected                                                  | iOS (device, OS, date, result) | Android (device, OS, date, result) |
| --- | ------------------------------------------------------- | --------------------------------------------------------- | ------------------------------ | ---------------------------------- |
| 1   | App installed, app not running (cold start)             | App opens on the invite screen, once                      | —                              | —                                  |
| 2   | App in background                                       | App resumes on the invite screen, once                    | —                              | —                                  |
| 3   | App in foreground (link from a notification/split view) | Invite screen opens once                                  | —                              | —                                  |
| 4   | Signed out, cold start with link                        | Login shown; invite screen after signing in               | —                              | —                                  |
| 5   | Same link tapped twice, a minute apart                  | Opens each time                                           | —                              | —                                  |
| 6   | App not installed                                       | Browser → store (or configured fallback)                  | —                              | —                                  |
| 7   | Association broken (wrong fingerprint / Team ID)        | Browser fallback; no app open                             | —                              | —                                  |
| 8   | Disabled link, app installed                            | App opens, stays where it is; `onError` reports not found | —                              | —                                  |
| 9   | Disabled/expired link, app not installed                | "Link unavailable" page (410)                             | —                              | —                                  |
| 10  | Device offline, app installed                           | App opens; no navigation; no crash                        | —                              | —                                  |
| 11  | Link inside WhatsApp                                    | Record actual behaviour                                   | —                              | —                                  |
| 12  | Link inside Telegram                                    | Record actual behaviour                                   | —                              | —                                  |
| 13  | Link inside Instagram                                   | Record actual behaviour                                   | —                              | —                                  |
| 14  | AASA changed (iOS)                                      | Record time until devices pick it up                      | —                              | n/a                                |

For every failure note the OS version, where the link was tapped, and the output of
`adb shell pm get-app-links <package>` (Android) or the Apple CDN response (iOS).

## Deferred links (decision 0019)

> **Results: not executed.** The scenarios can be run now — the Android and Kotlin Multiplatform
> SDKs 0.4.0 (released 2026-11-25) implement deferred links with the three store sources, and
> the server side is deployed to production — but none has been: so far the feature is covered
> by unit tests only. D7, D8, D15, D19, D20 and D24 can also be run with a test app that only prints
> what the store's install referrer returns, and they decide whether the Huawei and Samsung
> rows of the store table are right.

Preconditions: `deferredLinksEnabled` on; an app build with `deferredLinks` on and the store's
referrer library, **published in the store under test** (record which track); the app not
installed; a debug screen showing `deferredLinkStatus` and, for the recording scenarios, the raw
referrer string.

| #   | Scenario                                                                                                                     | Expected                                                                          | Result (device, OS, store app version, date) |
| --- | ---------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- | -------------------------------------------- |
| D1  | Tap link in Messages → Chrome → Play Store app → Install → Open from the Play Store                                          | Invite screen opens once; status `delivered`                                      | —                                            |
| D2  | As D1, but open the app from the launcher                                                                                    | Same                                                                              | —                                            |
| D3  | As D1, first launch 2 hours after install                                                                                    | Same                                                                              | —                                            |
| D4  | As D1, first launch more than 24 hours after the tap                                                                         | Home screen; status `notFound`                                                    | —                                            |
| D5  | As D1, device offline at first launch, online at the second                                                                  | Home screen first (`pending`); invite screen on the second launch                 | —                                            |
| D6  | Tap link, leave the listing, later find the app by searching in Play                                                         | Record whether the referrer survives; expected `noReferrer`                       | —                                            |
| D7  | Tap link inside Instagram / Facebook / Telegram / WhatsApp in-app browsers                                                   | Record: store app or store website? referrer present?                             | —                                            |
| D8  | As D7 with a test link that redirects to `market://details?id=…&referrer=…`                                                  | Record the behaviour (input for a later decision; not shipped)                    | —                                            |
| D9  | Install from a Play internal test track / internal app sharing                                                               | Record whether a referrer is delivered                                            | —                                            |
| D10 | Tap a normal link of the app right after install, before the first launch                                                    | That link opens once; status `superseded`; no second navigation                   | —                                            |
| D11 | First launch delivered; force-stop; launch again                                                                             | No navigation; status `notFirstLaunch`                                            | —                                            |
| D12 | Delivered; clear app data; launch again                                                                                      | No navigation (id already redeemed); status `notFound`                            | —                                            |
| D13 | Uninstall, reinstall from the launcher's Play shortcut without tapping a link                                                | Record what referrer Play returns; expected no navigation                         | —                                            |
| D14 | Existing installation updates to the first app version with the feature                                                      | No check, no navigation; status `notFirstLaunch`                                  | —                                            |
| D15 | Store URL with the owner's own `referrer` and campaign parameters, total over 300 characters                                 | Link delivered; record the string the app received                                | —                                            |
| D16 | Device without the store app (or with it disabled)                                                                           | App starts normally; status `unavailable`                                         | —                                            |
| D17 | Link disabled between tap and first launch                                                                                   | Home screen; status `notFound`                                                    | —                                            |
| D18 | Measure app start time with and without `deferredLinks`                                                                      | No measurable difference before the first frame                                   | —                                            |
| D19 | Huawei device: country rule or Android fallback to `https://appgallery.cloud.huawei.com/appDetail?pkgName=…` → install       | Record the exact string in provider column 5 (encoded? complete?); link delivered | —                                            |
| D20 | Samsung device: Android fallback to `https://apps.samsung.com/appquery/appDetail.as?appId=…` → install                       | Record: did Galaxy Store open directly or through the web page? referrer string?  | —                                            |
| D21 | As D20 with a test redirect to `samsungapps://ProductDetail/<package>?referrer=…`, and D19 with `hiapplink://…`              | Record the behaviour (input for a later decision; not shipped)                    | —                                            |
| D22 | App with all three referrer sources, installed from Google Play on a Samsung device                                          | Play's referrer is used; the other sources answer without delay                   | —                                            |
| D23 | Landing page ("always show the landing page"): tap "Get it on Google Play"; separately tap "Open in the app" without the app | Both end in the Play Store app with the referrer; link delivered                  | —                                            |
| D24 | AppGallery: read the provider without the manifest `<queries>` entry and permission, then with them                          | Record which is needed on Android 11+                                             | —                                            |

### iOS options

> **Results: not executed.** The scenarios can be run now — the iOS SDK (Swift) and Kotlin
> Multiplatform 0.4.0 (released 2026-11-25) implement both flows — but none has been: unit tests only, no
> device, no real pasteboard. I10–I17 additionally need a service with the matching secret set,
> which the hosted production service does not have today. I3, I8 and I9 can be run with Safari
> alone (the page and the clipboard); the rest need an app.

Preconditions: an application with an iOS bundle ID and App Store URL; for I3–I9
`iosDeferredClipboard` on and an app with a paste control wired to `redeemPastedLink`; for
I10–I14 `iosDeferredMatching` on, the link marked "allow probabilistic matching", and an app
with `allowProbabilisticMatching`.

| #   | Scenario                                                                                            | Expected                                                                                  | Result (device, iOS, date) |
| --- | --------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- | -------------------------- |
| I3  | Clipboard: Safari → page → Copy link and get the app → install → open → Paste                       | App Store **app** opens after the copy; invite screen opens; no system alert at any point | —                          |
| I4  | I3 without tapping Paste                                                                            | Nothing is read; no alert; app stays on its first screen                                  | —                          |
| I5  | I3 with other text copied in between                                                                | Paste gives `notOurs`; nothing is sent; no navigation                                     | —                          |
| I6  | I3 with a second Apple device nearby (Universal Clipboard)                                          | Record whether the link appears there                                                     | —                          |
| I7  | Apple's own option: custom product page with a deep link (iOS 18+): install → Open in the App Store | Record universal link versus custom scheme behaviour                                      | —                          |
| I8  | Clipboard page inside Instagram / Facebook / TikTok in-app browsers, and in Chrome for iOS          | Record: does the copy button appear, does the copy succeed, where does the store link go  | —                          |
| I9  | Clipboard page with content blockers / script disabled                                              | Plain store button and the link as text; manual copy and paste works                      | —                          |
| I10 | Matching: Safari tap on Wi-Fi → install → first launch on the same Wi-Fi within the window          | Link delivered with `isProbabilisticMatch`; record how long after the tap                 | —                          |
| I11 | I10 with iCloud Private Relay on; and with a VPN app on                                             | No match (`notFound`); nothing delivered                                                  | —                          |
| I12 | I10 switching from Wi-Fi to mobile data between tap and launch; and on mobile data throughout       | Record: no match in the first case; in the second, whether the carrier keeps the address  | —                          |
| I13 | Two phones on the same Wi-Fi tap two allowed links; either installs and launches                    | Neither gets a link; "Ambiguous, refused" counts for both links                           | —                          |
| I14 | One phone taps an allowed link; a **different** phone on the same Wi-Fi installs and launches first | That phone gets the first person's link — the documented failure. Record that it happens  | —                          |
| I15 | iPad with default Safari settings taps an allowed link                                              | Record the User-Agent class; expected: treated as desktop, no candidate                   | —                          |
| I16 | iOS 26 or later: compare the OS version in Safari's User-Agent with the real one                    | Record (decides whether the OS version could ever join the signal)                        | —                          |
| I17 | Both options on: tap, copy, install, paste                                                          | Pasted link delivered once; no second navigation from matching                            | —                          |

There are no scenarios for a Smart App Banner page: it is not built.

## Deferred links of links without an API call (decision 0045)

> **Results: not executed.** Built on 2026-11-30 and not deployed; the SDK versions it needs
> (iOS, Android and Kotlin Multiplatform 0.6.0, the other SDKs 0.5.0) are not released. Covered by
> API tests, SDK unit tests and one browser test against the local Worker only.

Preconditions: the server with migration `0031`; path links on with `/product/*` allowed and `id`
a payload key, Firebase long links on with your web domain; `deferredLinksEnabled` (Android) or
`iosDeferredClipboard` (iOS) on; an app build with one of the versions above and `deferredLinks`
on, **without** the `parameterLinks` option unless a scenario says so; the app not installed; a
debug screen showing `deferredLinkStatus` and the delivered `uri`, `routePath` and `payload`.

| #   | Scenario                                                                                                                               | Expected                                                                                                                                     | Result (device, OS, store, SDK, date) |
| --- | -------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------- |
| DP1 | Android: tap `https://<app>.strybok.link/product/42?id=7&other=x` in Chrome → Play Store app → install → open                          | Route `/product/42`, payload `{"id":"7"}`, `uri` without `other`; status `delivered`; Analytics → Links without an API call: 1 deferred open | —                                     |
| DP2 | As DP1 with a long link on the custom domain, `/?link=https://<web domain>/product/42?id=7&apn=<package>&afl=…`                        | The same route and payload; record the referrer string the app received                                                                      | —                                     |
| DP3 | As DP1 with the `parameterLinks` option set; then tap a normal link of the app right after install, before the first launch            | Delivered with the option too; with the normal link first: that link opens once, status `superseded`                                         | —                                     |
| DP4 | As DP1, then switch path links off between the tap and the first launch                                                                | Home screen; status `notFound`; no deferred open counted                                                                                     | —                                     |
| DP5 | As DP1 with an app on Android SDK 0.5.0 (released); then `/promo?id=7` (allow `/promo`) with the same old build after reinstalling     | `/product/42`: nothing delivered, status `failed`, one deferred open counted (the documented loss); `/promo`: delivered with `{"id":"7"}`    | —                                     |
| DP6 | iOS: Safari → `https://<app>.strybok.link/product/42?id=7&other=x` → "Copy link and get the app" → install → open → Paste              | The copied text is `https://<host>/product/42?id=7&strybok_click=dc_…`; paste delivers route and payload; no system alert                    | —                                     |
| DP7 | As DP6 with a long link with `afl`, `ifl` and `ofl`; before pasting, open the copied text in Safari once                               | Copied text has only `link` and `strybok_click`; record where Safari goes; paste still delivers once                                         | —                                     |
| DP8 | As DP6 with an app on iOS SDK 0.5.0 (released)                                                                                         | Paste answers `notOurs`; nothing is sent                                                                                                     | —                                     |
| DP9 | iOS with matching on (a service with the matching secret): tap a path link on Wi-Fi without copying, install, launch on the same Wi-Fi | No match: path links never get a candidate; status `notFound`                                                                                | —                                     |

## Custom domains (decision 0020)

Run on production on 2026-11-25 with `strybok-test.stepaniuk.dev` (its DNS is on Cloudflare, in
the same account as the `strybok.link` zone; CNAME "DNS only") and a test application with
made-up identifiers. Scenarios that need an app build, a device or a second workspace are still
open. Needs the one-time setup in
deployment.md, a hostname you control (for
example `go.<your domain>`) and an app build that declares it.

**Since 2026-11-27 the flow is different** (decision 0020, amendment): a claim reaches Cloudflare
only once its TXT record has been seen, so Cloudflare's validation starts at that check, not when
the CNAME is created. The 2026-11-25 results below were obtained with the previous flow, where the
hostname was created at Cloudflare at claim time; the amended flow has **not been run yet**. Watch
**SSL/TLS → Custom Hostnames** of the `strybok.link` zone while running C1, C1a and C1b.

| #   | Scenario                                                                                                            | Expected                                                                                                                                                                                                                                                                                        | Result                                                                                                                                                                                                                                                                                                                             |
| --- | ------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| C1  | Add the hostname, create the TXT record and the CNAME, refresh until `active`; record how long each took to be seen | Nothing in Custom Hostnames until a check finds the TXT record; that check creates the hostname, Cloudflare reports it active a few minutes later (about 2 + 2 on 2026-11-25), counted from that check; then `https://<host>/.well-known/*` return 200 JSON identical to the managed hostname's | Previous flow ✅ 2026-11-25: TXT found on the first check; Cloudflare said "does not CNAME to this zone" right after the CNAME, hostname active about 2 min later, certificate (HTTP) about 2 min after that; files identical, 200 JSON, no redirect; `/hello` 302, `resolve` accepted the host, unknown slug 404. Amended flow: — |
| C1a | Create only the CNAME (no TXT record) and wait a few checks                                                         | Stays `pending`, "Waiting for the TXT record"; never appears in Custom Hostnames (no certificate is issued); nothing served; removed after 72 hours                                                                                                                                             | —                                                                                                                                                                                                                                                                                                                                  |
| C1b | Second workspace: claim a hostname whose old CNAME (and old TXT record) still point at us                           | Stays `pending` with "wrong value"; never appears in Custom Hostnames; never served; the real owner can claim it after it expires                                                                                                                                                               | —                                                                                                                                                                                                                                                                                                                                  |
| C1c | Look the TXT name up before creating the record, then create it                                                     | Record how long the negative cache delays "found"                                                                                                                                                                                                                                               | —                                                                                                                                                                                                                                                                                                                                  |
| C2  | Customer DNS on Cloudflare: CNAME as "DNS only", and separately proxied                                             | Record which one validates; the TXT record works in both                                                                                                                                                                                                                                        | Partly, 2026-11-25: "DNS only" validated (hostname and certificate active); proxied not tried. Visitors got the zone's own certificate (`*.stepaniuk.dev`, same Cloudflare account), not the one Cloudflare for SaaS issued                                                                                                        |
| C3  | App build without the custom domain: tap `https://<host>/<slug>`                                                    | Browser fallback (no app); the managed hostname still opens the app                                                                                                                                                                                                                             | —                                                                                                                                                                                                                                                                                                                                  |
| C4  | App build with both hosts (entitlement, intent filter, `allowedHosts`): tap links on both hostnames                 | The app opens for both; `adb shell pm get-app-links` lists both hosts as `verified`                                                                                                                                                                                                             | —                                                                                                                                                                                                                                                                                                                                  |
| C5  | Android 11 or lower, build that declares the custom domain while it is still pending                                | Record: App Links verification fails for the managed hostname too (why only active ones are added)                                                                                                                                                                                              | —                                                                                                                                                                                                                                                                                                                                  |
| C6  | Make it primary; create a link in the dashboard and with `createLink`                                               | Both URLs use the custom domain; old managed URLs keep working                                                                                                                                                                                                                                  | Partly, 2026-11-25: the dashboard's link URL and QR code used the custom domain and the managed URL kept redirecting; `createLink` not tried                                                                                                                                                                                       |
| C7  | Remove the domain, keep both records                                                                                | The hostname stops answering (Cloudflare's own error page); record what a visitor sees                                                                                                                                                                                                          | ✅ 2026-11-25: Cloudflare listed no custom hostnames; the host answered Cloudflare error 522; `resolve` refused its URLs. Both records were then deleted                                                                                                                                                                           |
| C8  | Add a hostname and remove it before creating any record                                                             | Removed at once (204); nothing was ever in Custom Hostnames                                                                                                                                                                                                                                     | —                                                                                                                                                                                                                                                                                                                                  |

## Diagnostics and the link simulator (decision 0030)

> **Results: not executed.** Built and tested against the local database and local fakes of
> Apple's CDN and Google; the Worker has never asked the real services. Needs an application
> whose iOS and Android identifiers belong to a real app build, and that build on a phone.

| #   | Scenario                                                                                      | Expected                                                                                                                             | Result |
| --- | --------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ | ------ |
| DG1 | Setup → "Check with Apple and Google"; compare with `curl -i` of Apple's CDN URL for the host | The Apple check states what curl shows (copy or failure reason, `max-age`); Google's answer matches `assetlinks:check` asked by hand | —      |
| DG2 | Change the Team ID, run again at once and again hours later                                   | First "Apple's copy is older" with how long it may stay, later "OK"; record how long Apple took                                      | —      |
| DG3 | Add a fingerprint, run again; then `adb shell pm get-app-links <package>` on the phone        | Google first "does not link … (yet)", then "OK"; record how long Google and the phone took                                           | —      |
| DG4 | "Test this link" for Safari, Instagram (iOS and Android) and Chrome, app installed or not     | What the phone does matches step 1, the page or redirect matches step 2, and the app gets the route and payload of step 3            | —      |

## iOS in-app browsers (decision 0034)

> **Results: not executed.** Built and tested against the local Worker only, with sample
> User-Agents; no iPhone and no in-app browser was involved. Needs an iOS build whose Associated
> Domains list the app's hostname and its alternate hostname (`<label>--alt.<base>`, shown on the
> setup screen), whose SDK has both in `allowedHosts`, and "Open in the app" for iPhone switched
> on. Post the link in a story, a post, a comment or a direct message of each app, as people
> would.

| #    | Scenario                                                                                                                  | Expected                                                                                                                   | Result |
| ---- | ------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- | ------ |
| IA1  | Instagram (iOS), app installed: tap the link                                                                              | No "Open in the app" since 2026-11-28 (Branch: Instagram never hands such a tap to iOS); the page says how to open Safari  | —      |
| IA2  | Facebook and Messenger (iOS), app installed: the same                                                                     | Expected from Branch's documentation: the app opens on the link's screen; record it                                        | —      |
| IA3  | X, LinkedIn, WeChat (iOS), app installed: the same                                                                        | Record it; X may not be recognised at all (Safari view) and then redirects as in Safari                                    | —      |
| IA4  | TikTok, Snapchat, LINE (iOS), app installed: the same                                                                     | Unknown: record it                                                                                                         | —      |
| IA5  | Any of them, app **not** installed: "Open in the app"                                                                     | The same page on the other hostname (button back, App Store button); never a loop that moves by itself                     | —      |
| IA6  | An app version without the alternate hostname in its entitlement                                                          | The same page on the other hostname; the app does not open                                                                 | —      |
| IA7  | After IA1–IA4: the link's analytics                                                                                       | Each tap the browser kept is one "Visit on the alternate hostname" and a second browser fallback; app opens are `app_open` | —      |
| IA8  | Apple's CDN: `curl -i https://app-site-association.cdn-apple.com/a/v1/<alternate>`                                        | 200 with the app's App ID once a device installed the build; Diagnostics show the same                                     | —      |
| IA9  | Safari and Android with the switch on, "Always show the landing page" off                                                 | Unchanged: Safari opens the app or the App Store as before; Android's page has its `intent:` button                        | —      |
| IA10 | Safari, "Always show the landing page" on, app installed: paste the link into the address bar, then tap "Open in the app" | Expected from Apple's documentation: the app opens on the link's screen; record it                                         | —      |
| IA11 | The same with the app **not** installed, and in Chrome and Firefox for iOS with it installed                              | Not installed: the same page on the other hostname (button back). Chrome, Firefox: unknown, record it                      | —      |

## Bots, AI agents, Pinterest and Telegram (decision 0040)

> **Results: not executed.** Built and tested against the local Worker only, with sample
> User-Agents; no real bot, AI agent, Pinterest or Telegram app was involved.

| #   | Scenario                                                                                                      | Expected                                                                                                                                                              | Result |
| --- | ------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| BT1 | Paste a link into WhatsApp, Telegram, Slack and iMessage chats; open the link's analytics                     | Each preview shows the link's title and image; **Bots and AI agents** lists them under Link previews (WhatsApp, Telegram, Slack, Apple Messages); no browser fallback | —      |
| BT2 | Ask ChatGPT, Claude and Perplexity to read the link; let ChatGPT agent open it                                | They reach the destination; counted under AI assistants (ChatGPT-User, Claude-User, Perplexity-User, ChatGPT agent if it signs); no `link.clicked` webhook            | —      |
| BT3 | The same link in Comet or Atlas, and in Claude in Chrome                                                      | Counted as a browser fallback (not recognisable), as the docs say                                                                                                     | —      |
| BT4 | Pinterest (iOS and Android): tap a link in a pin                                                              | The in-app page (not the bare preview page), on iOS without "Open in the app"; "In-app browsers" shows Pinterest; record Android's User-Agent                         | —      |
| BT5 | Telegram (iOS and Android), app installed and not: tap the link in a chat; open it from a mini app on Android | Chat, installed: Telegram opens the app (from its source code). Not installed: the redirect, as in Safari or Chrome. Mini app: the page without "Open in the app"     | —      |

## Routing rules (decision 0039)

> **Results: not executed.** Built and tested against the local Worker only, with User-Agent
> strings from documentation and bug reports. Give a test link the rules Tablet → `/tablet`,
> macOS → `/mac`, iOS (iPhone) and iPadOS below 17 → `/old-ios`, Languages `uk` → `/uk`, in that
> order, with the app **not** installed. For each row also run **Test this link** with the same
> choices and compare.

| #   | Scenario                                                                                                    | Expected                                                                                     | Result |
| --- | ----------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- | ------ |
| RR1 | iPad, Safari with its default settings                                                                      | `/mac`: a Mac's User-Agent (record it)                                                       | —      |
| RR2 | The same iPad, Safari → "Request Mobile Website" (and Chrome on the iPad)                                   | `/tablet` (Chrome: record which)                                                             | —      |
| RR3 | Android tablet under 10" in Chrome; a 10"+ tablet with 8 GB in Chrome; a Samsung tablet in Samsung Internet | Under 10": `/tablet`. 10"+: the desktop destination (Linux), record the User-Agent each sent | —      |
| RR4 | iPhone on iOS 16 (or older) in Safari; an iPhone on iOS 26 in Safari, Chrome and Firefox                    | iOS 16: `/old-ios`. iOS 26: the store; record the version each browser reported              | —      |
| RR5 | Android phone with the system language Ukrainian, then English first and Ukrainian second                   | `/uk`, then the store                                                                        | —      |
| RR6 | Inside Instagram on an iPhone on iOS 16 or older                                                            | The in-app page; its "Continue" button leads to `/old-ios`                                   | —      |

## Sign-in with Firebase Authentication (decision 0041)

> **Results: partly executed.** Tested with locally signed tokens and unit tests. On production on
> 2026-11-29 the owner signed up, confirmed and signed in, with the first version of the flow:
> Firebase's own page, which led nowhere afterwards. The links now go on to Strybok's
> `/auth/action` page, and the confirmation screen continues by itself; **F1–F6 below are
> deferred, as the owner chose on 2026-11-29**.
>
> - **What F2 settles.** The emails ask Firebase to hand the code on to
>   `https://app.strybok.com/auth/action?next=…` (`handleCodeInApp`), because Firebase refuses
>   template changes, a custom action URL among them, on this project. Firebase's documentation
>   is ambiguous about this for the web. If its own page still opens, record that; the page then
>   sends the person on to `/auth/action`, which continues.
> - **What you need.** The dashboard on `app.strybok.com` and two addresses you can read, one of
>   them without an account.

| #   | Scenario                                                                       | Expected                                                                                                                                                                                          | Result |
| --- | ------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| F1  | **Create an account** with the second address                                  | The "Confirm your email" screen names the address. An email from "Strybok" `<noreply@strybok.firebaseapp.com>` arrives (check spam too); **Send the link again** sends another one                | —      |
| F2  | Open the email's link on **another device** (a phone), keep the first tab open | The link opens `app.strybok.com/auth/action` ("Email confirmed"), not a Google page. The first tab goes on to the dashboard by itself within a few seconds, without asking for the password again | —      |
| F3  | Sign in with a wrong password, then with an address that has no account        | "Wrong email or password." both times                                                                                                                                                             | —      |
| F4  | **Forgot your password?** with the first address, open the link                | `app.strybok.com/auth/action`, "Choose a new password" for that address; **Save and sign in** opens the dashboard; the old password no longer works                                               | —      |
| F5  | Open the same reset link again; sign up from an invitation link and confirm    | "This link was used already, or it is not complete." with **Ask for a new link**; after the confirmation, the invitation page opens, not the overview                                             | —      |
| F6  | **Create an account** again with the first address                             | "An account with this email address exists already…" (sign-up reveals it; record it)                                                                                                              | —      |

## Team members and invitations (decision 0023)

> **Results: not executed.** Built and tested against the local database with the dev sign-in
> and with locally signed tokens; never tried with real Firebase accounts or in production. Needs
> two Firebase accounts with confirmed addresses you can read (F1–F2), in a throwaway workspace.
> T7 and T8 (the viewer role and the activity log, decision 0038) are not deployed yet.

| #   | Scenario                                                                                                 | Expected                                                                                                                                                     | Result |
| --- | -------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------ |
| T1  | Owner invites the second account's address as **Member**; in a private window, open the link             | Sign-in page with the invitation note; after signing in (or creating and confirming the account) the page names the workspace and "a member"; **Join** works | —      |
| T2  | Before T1's Join: sign in with a third account, or invite with a different capitalisation of the address | Third account: "for another email address", without naming it. Capitalisation: accepted (the `email` claim is compared lower-cased)                          | —      |
| T3  | As the member: Apps, Setup, Links, Members, API keys, Workspace                                          | Apps read-only, links can be created and edited, no Members or API keys pages, no export or deletion; the API answers 403 to a key creation                  | —      |
| T4  | Owner: open the used link again; revoke a second invitation and open its link; let one expire (or SQL)   | "already been used" / "revoked" / "expired"; a day after expiry the link says "does not work" and the row is gone                                            | —      |
| T5  | Owner transfers ownership to the member; the former owner leaves                                         | New owner sees export and deletion; the former owner is an admin, then gone; the activity lists every step, current members by address                       | —      |
| T6  | Before T5: the owner tries **Leave and delete my data**; check the members page                          | Refused: the page says they are the only owner and offers to transfer or delete; the members page shows the member's real address                            | —      |
| T7  | Owner invites the second account as **Viewer**; as the viewer: Apps, Links, a link, Setup, Activity      | Everything a member reads; no New link, Import CSV, selection, edit form or Disable; a note says why; the API answers 403 to a link creation                 | —      |
| T8  | Owner: after T1–T7, open **Activity**; filter by Links, by the second account, by today's date           | Every step is listed with its actor's real address and the changed fields; the filters narrow it; "Load more" past 50 entries                                | —      |

## Workspace export and deletion (decision 0022)

> **Results: not executed.** Built and tested against the local database and a fake Cloudflare;
> never tried in production. Use a throwaway workspace: deletion cannot be undone from the
> dashboard.

| #   | Scenario                                                                                                                                                              | Expected                                                                                                                                                                                                                                                                                                                            | Result |
| --- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| W1  | Workspace with an app, links (one with campaign defaults), an API key and an active custom domain: **Export**                                                         | A file `strybok-<name>-<day>.json`, `"format": "strybok-export/1"`, `"complete": true`; everything the dashboard shows is in it; searching it finds no `ciphertext`, hash or `key_hash`                                                                                                                                             | —      |
| W2  | Same workspace: **Delete workspace** with the exact name; then open a link on the managed hostname and on the custom domain                                           | Both stop at once (404 page; the custom domain soon gives Cloudflare's own error); Custom Hostnames no longer lists it; for every table no row with the workspace's ids is left; `released_hostnames` has the managed hostname                                                                                                      | —      |
| W3  | **Leave and delete my data** with one workspace owned alone and, if possible, one shared with a second owner                                                          | First with a wrong password: refused, nothing deleted. With the right one: "Your data and your sign-in record were deleted", signed out; the owned one is gone, the shared one stays with the other owner; signing in again says "Wrong email or password."; the account is gone from the Firebase console (Authentication → Users) | —      |
| W4  | On staging only: note the time, delete a test workspace, then restore D1 Time Travel to before the deletion                                                           | The workspace comes back (why a restore must be followed by deleting again what had been deleted after the restore point)                                                                                                                                                                                                           | —      |
| W5  | On staging (amendment of 2026-11-30): a throwaway workspace on Business with 12 custom domains that reached Cloudflare (their TXT records seen); **Delete workspace** | The answer (network panel) lists 10 `deleted` and 2 `retrying`; Custom Hostnames at Cloudflare still lists those 2; Workers Logs `workspace deleted` with `customDomainsRetrying: 2`; after the next daily run (03:17 UTC) both are gone from Cloudflare and from `custom_hostname_removals`                                        | —      |

## Web banner on a website (decision 0024)

> **Results: not executed.** Built and tested with a simulated DOM, the local Worker and Chrome
> with iPhone and Android user agents; never on a device, in Safari or in an in-app browser. Needs
> a test page on a public HTTPS site with the script tag, an app build with Universal Links / App
> Links working for the link host, and a link of that app.

| #   | Scenario                                                                                                 | Expected                                                                                                      | Result |
| --- | -------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- | ------ |
| B1  | iPhone, Safari, app installed: open the page, tap **Open**                                               | The app opens at the link's screen; the SDK's `app_open` carries `utm_source=website`, `utm_medium=banner`    | —      |
| B2  | iPhone, Safari, app not installed: tap **Open**                                                          | The link's iOS fallback (App Store); the link's analytics count a browser fallback with source `website`      | —      |
| B3  | Android, Chrome, app installed and App Links verified: tap **Open**; then the same without the app       | The app opens at the link's screen; without it the Play Store (with the referrer when deferred links are on)  | —      |
| B4  | iPad with default settings (desktop user agent), and a desktop browser                                   | iPad: the banner shows. Desktop: nothing at all                                                               | —      |
| B5  | Close the banner, reload, open another page of the site; change the device date past `dismissDays`       | Stays hidden on the site; back after the days have passed                                                     | —      |
| B6  | Safari private browsing, and with content blockers on                                                    | Private: shows, closing lasts for the page view. Blockers: record whether the script or the banner is blocked | —      |
| B7  | The page inside Instagram / Facebook / TikTok in-app browsers and Chrome for iOS: tap **Open**           | Record where each ends up (the app, the store, the page)                                                      | —      |
| B8  | A single-page app changes `strybok:link` on navigation; tap on the second page                           | The second page's link opens                                                                                  | —      |
| B9  | The site's own strict CSP (`script-src` the link host only, no `'unsafe-inline'` for styles), Safari 17+ | Banner shown with its styles; nothing in the console but what the page itself causes                          | —      |
| B10 | Light and dark mode, landscape, a phone with a notch, VoiceOver and TalkBack                             | Readable in both; clear of the notch; announced as a region with the title, a link and "Close"                | —      |

## Web banner rules and languages (decision 0047)

> **Results: not executed.** Built and tested with a simulated DOM, the local Worker and Chrome
> with iPhone and Android user agents and a set `locale`; not deployed. Needs what B1–B10 need and
> a test site with the pages `/product/1`, `/product/gift-cards`, `/about` and `/каталог/1`, one
> version of it a single-page app. Give the banner the pages `/product/*` and `/каталог/*`, never
> `/product/gift-cards*`, the default texts' language `en` and a translation `uk`.

| #   | Scenario                                                                                                                      | Expected                                                                                                                                          | Result |
| --- | ----------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| BR1 | iPhone, Safari, phone language Ukrainian: open `/product/1`, `/каталог/1`, `/about`, `/product/gift-cards`                    | The first two: the Ukrainian texts, and VoiceOver reads them in Ukrainian. The other two: no banner                                               | —      |
| BR2 | Android, Chrome: the same pages with the phone in English (UK), then in French                                                | The English default texts on the first two both times; nothing on the others                                                                      | —      |
| BR3 | The single-page app: from `/product/1` to `/product/gift-cards` and back, without changing its title; Safari, Chrome, Firefox | Chrome: the banner hides and comes back at once. Safari and Firefox: record when (at once with the Navigation API, else on going back or a touch) | —      |
| BR4 | An Arabic translation, a phone in Arabic                                                                                      | The texts read from right to left; nothing overlaps                                                                                               | —      |
| BR5 | Instagram's and Facebook's in-app browsers, iOS and Android, phone language Ukrainian                                         | Record which texts show: what these web views report as their languages                                                                           | —      |
| BR6 | Staging only: roll the API back to the version before 0047, open the site; roll forward                                       | The banner with rules and a translation is switched off (no banner), a banner without them still shows; after rolling forward, both show again    | —      |

## API usage (decision 0027)

> **Results: not executed.** Built and tested against the local database and in a local browser;
> never tried in production. Use a throwaway key with `links:read` and `links:write` only.

| #   | Scenario                                                                                                                                               | Expected                                                                                                                   | Result |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------- | ------ |
| U1  | Three requests with the key that work (`GET /v1/me`, a link list, a link creation) and one it lacks the scope for (`GET /v1/apps/:id`); open **Usage** | Today: 3 succeeded and 1 client error for that key, the same in the chart's tooltip, the day's table and the per-key table | —      |
| U2  | The same key writes 130 times within a minute (`PATCH` one link with the same body)                                                                    | The writes over 120 are refused with 429 and counted as rate limited                                                       | —      |
| U3  | Revoke the key, use it once more, reload **Usage**                                                                                                     | The 401 is not counted; the key stays listed as revoked, with its numbers                                                  | —      |
| U4  | As a member of the workspace                                                                                                                           | No **Usage** entry; `/settings/usage` says it is for owners and admins                                                     | —      |
| U5  | Next day, Cloudflare dashboard → D1 → the database's metrics                                                                                           | Rows written grew by about the number of counted requests; nothing else unexplained                                        | —      |

## Webhooks (decision 0025)

> **Results: not executed.** Built and tested with a fake receiver and, in the browser test, a
> receiver on the developer's machine; not deployed, and no webhook has ever been delivered to a
> real endpoint on the internet. Needs a public HTTPS endpoint you control that shows the requests
> it receives (a small server of your own is best: the bodies carry your link data).

| #   | Scenario                                                                                                                                                                 | Expected                                                                                                                                                                                                                                                 | Result |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| WH1 | Add an endpoint for all five events; copy the secret; **Send test event**                                                                                                | "Delivered: HTTP 200 …"; the endpoint received `webhook.test` with `webhook-id`, a `webhook-timestamp` within seconds of now and one `webhook-signature`, which the code of `doc/webhooks.md` verifies with the secret                      | —      |
| WH2 | Create a link in the dashboard; open it in a desktop browser, on an Android phone (store) and inside Instagram; open it once with the app installed (the SDK reports it) | `link.created`; three `link.clicked` with `fallback_visit`, `store_redirect` and `in_app_browser_view`; a `link.app_opened` with `reportedBy: "app"`; no body contains an IP address or User-Agent; redirects are as fast as before; record the CPU time | —      |
| WH3 | Make the endpoint answer 500 (or 404); trigger an event; fix the endpoint                                                                                                | The delivery shows "Retrying" with the next attempt about 5 minutes later; the retry arrives 5–10 minutes after the first attempt; once fixed, the next retry succeeds and the endpoint is Active again; Workers Logs shows the retry run's counts       | —      |
| WH4 | **Rotate secret**; send a test event; send another more than 24 hours later                                                                                              | First: two signatures, the new secret's first, both verify; later: only the new one                                                                                                                                                                      | —      |
| WH5 | Try to add `https://api.strybok.com/x`, `https://<app>.strybok.link/x`, an IP address and an `http://` URL                                                               | Each refused with a message under the URL field; nothing is sent                                                                                                                                                                                         | —      |
| WH6 | With path links on (decision 0033): open `https://<app>.strybok.link/<allowed route>?<payload key>=x&other=y&utm_source=t` on a desktop and a phone                      | One `link.clicked` each with `slug: null`, the kind's hidden link as `linkId`, `parameterLink` with the route and `{"<key>": "x"}`, `campaign.source` `t`; nothing of `other`; no `link.app_opened` when the app reports opening it                      | —      |

## Idempotency keys (decision 0037)

> **Results: not executed.** Built and tested against the local database and in a local browser
> that lost the answers on purpose; not deployed. Use a throwaway API key with `links:write`, a
> test application, and delete what the steps create.

| #   | Scenario                                                                                                                                       | Expected                                                                                                                               | Result |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| IK1 | `POST /v1/apps/:appId/links` with `Idempotency-Key: "<new UUID>"` and a body without a slug, twice; then the same key with another `routePath` | 201 twice with the same link id, the second with `Idempotent-Replayed: true`; one link in the list; then `422 IDEMPOTENCY_KEY_REUSED`  | —      |
| IK2 | The same as IK1 with `curl --max-time 0.05` for the first request (it gives up before the answer), then without the limit                      | The second gets the replay of a link that exists once — the first request finished after its client gave up                            | —      |
| IK3 | In the dashboard with the browser's network panel open: create a link, an app, a custom domain, an API key and a webhook endpoint              | Each `POST` carries `Idempotency-Key` with a quoted UUID, a new one each time, and passes the CORS preflight; no `Idempotent-Replayed` | —      |
| IK4 | Next day, after the daily job: `wrangler d1 execute DB --remote --command "SELECT count(*) FROM idempotency_keys"`; Workers Logs               | Only rows of the last 24 hours; the job logged `idempotency keys purged`; D1's rows written grew by about three per request with a key | —      |

## Operator alerts (decision 0036)

> **Results: not executed.** Built and tested with fakes of Telegram, a chat webhook and the
> `send_email` binding; not deployed, and no message has gone to a real service. Needs the
> operator account, a throwaway link, and at least one channel set up as in
> deployment.md.

| #   | Scenario                                                                                                                                 | Expected                                                                                                                                                                                                                                                             | Result |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| OA1 | Without any channel: send a report about the throwaway link through `https://api.strybok.com/report`, with an email address              | Operator → Alerts: "New abuse report: …" unread, with the link and the workspace; the tab and the status line count it; **Where alerts are sent** says every channel is not configured                                                                               | —      |
| OA2 | Set up Telegram; **Send test alert**                                                                                                     | "Delivered in … ms"; the chat shows "Test alert from Strybok"; the channel says "Last delivery OK"                                                                                                                                                                   | —      |
| OA3 | Send another report (with a description that names a person and an email address); wait up to five minutes                               | One message naming "New abuse report: …" with a link that opens that alert; neither the description, the address, the link nor the workspace's name is in it                                                                                                         | —      |
| OA4 | Send three reports within a minute                                                                                                       | One message for all three about 5–10 minutes after the previous one, not three                                                                                                                                                                                       | —      |
| OA5 | Set up email (Email Routing or Email Sending, a verified address, the binding); **Send test alert**, then a report                       | The test mail and an alert mail arrive at the verified address, from the configured sender, plain text; an unverified recipient shows `E_RECIPIENT_…` instead                                                                                                        | —      |
| OA6 | Set up a Slack or Discord webhook; **Send test alert**; break the URL (a wrong secret) and send a report                                 | The test arrives; with the wrong URL the channel shows "Last attempt failed …: http_4xx", Workers Logs `operator alert delivery failed`, and retries after 5, 10, 20 … minutes                                                                                       | —      |
| OA7 | The next morning                                                                                                                         | A "Daily summary for <yesterday> (UTC)" alert, sent to the channels a few minutes after 03:17 UTC; old reports are counted as open until closed                                                                                                                      | —      |
| OA8 | After P4 (Enterprise with 2 opens a month, the link opened three times): the next morning, after the daily job (amendment of 2026-11-30) | "A workspace reached the opens its Enterprise plan includes: 3 of 2 in <month> (UTC), counted through <yesterday>", with the workspace and **Find the workspace**; one message naming it, without the workspace's name; nothing new for that month the morning after | —      |
| OA9 | P6's workspace, at the daily run that pauses its new links; then `OPERATOR_ALERT_MUTED` set to the types of OA8 and OA9 (decision 0036)  | "New links paused for a workspace on <day> (UTC): … in <month> and <month>", sent once, not again on the following days; while muted, both types are listed under Operator → Alerts and sent nowhere                                                                 | —      |

## Plans and limits (decision 0042)

> **Results: not executed.** Built and tested against the local database and in a local browser;
> not deployed. Needs the operator account, a throwaway workspace of a second account (its owner)
> and a link of it with a desktop fallback. The pause of new links needs two whole calendar
> months over the limit, so P6 can only be watched on production over months, or on staging with
> the dates of the database moved by hand.

| #   | Scenario                                                                                                                                                                                                   | Expected                                                                                                                                                                                                                               | Result |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| P1  | As the owner: **Plan**; then as a viewer of the same workspace                                                                                                                                             | Free, $0, a bar for opens this month (UTC), apps (of 2), custom domains (of 1) and members with pending invitations (of 3); every plan side by side; the owner gets **Write to hello@strybok.com**, the viewer is told to ask an owner | —      |
| P2  | Create a second app, then a third; add a second custom domain; invite people until Members says 3 of 3, then one more                                                                                      | The second app is created, the third refused on the page with "The Free plan includes 2 apps per workspace…" and a link to the plan; the same for the domain and the third invitation; nothing was created                             | —      |
| P3  | As the operator: **Workspaces** → the workspace → **Change plan** → Pro, with a reason; then back to Free                                                                                                  | The badge says Pro, then Free; **Audit log** has both with the reason; the workspace's **Activity** says "Strybok changed the plan from Free to Pro" without the reason; the apps, domain and members created on Pro stay              | —      |
| P4  | As the operator: Enterprise with 2 opens a month; open the link three times in a desktop browser; reload the dashboard as the owner after each open                                                        | After two opens a yellow notice "100 % of this month's opens used: 2 of 2"; after three a red one, "More opens this month than the Enterprise plan includes: 3 of 2"; the link still redirects; members see no notice                  | —      |
| P5  | The next morning, after the daily job (03:17 UTC): `wrangler d1 execute DB --remote --command "SELECT * FROM workspace_daily_opens WHERE organization_id = '<id>'"`                                        | Yesterday's row with the browser and app opens of the workspace, the same numbers as its analytics; the Plan page's numbers unchanged; Workers Logs `plans maintained`                                                                 | —      |
| P6  | Two whole calendar months over the limit (staging, dates moved by hand, or production over months); the first daily job of the next month                                                                  | New links refused from the dashboard, an API key, the MCP server and a CSV import with "New links are paused…"; links still open and can be changed; links from the app still created; a plan change allows them again                 | —      |
| P7  | Amendment of 2026-11-30, a Free workspace with one app: two app creations at the same moment with the owner's token (`curl … & curl … & wait`); then, with Members at 2 of 3, two invitations the same way | One `201` and one `403 PLAN_LIMIT_REACHED` each time, never two `201`; the Plan page says 2 of 2 apps and 3 of 3 members                                                                                                               | —      |

## Application deletion (decision 0043)

> **Results: not executed.** Built and tested against the local database, a fake Cloudflare and
> in a local browser; not deployed. Use a throwaway app of a throwaway workspace with a second
> account as its admin: a deletion cannot be undone from the dashboard.

| #   | Scenario                                                                                                                                                                                                          | Expected                                                                                                                                                                                                                                                                                                            | Result |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| AD1 | As the admin: the app's **Setup** page; then `curl -X DELETE https://api.strybok.com/v1/apps/<id>` with the admin's token, and with an API key of the workspace                                                   | No "Delete this application" section; `403 FORBIDDEN` with `requiredRole: owner`; the key gets `403` too; the app is still there                                                                                                                                                                                    | —      |
| AD2 | As the owner, an app with two links (one disabled), an active custom domain and a few opens today: its **Setup** page                                                                                             | **Delete this application** at the bottom says "Its 2 links are deleted. The one that works now stops working at once, also where it was shared…"; names the custom domain, the analytics, the hostname never reused, the export, the 7 days; the button stays off until the exact name is typed and the box ticked | —      |
| AD3 | Delete it; open its link on the managed hostname, on the alternate hostname and on the custom domain; `GET /v1/public/resolve?url=<link>`                                                                         | The apps list with "<name> was deleted. Delete the DNS records (TXT and CNAME) of …"; the 404 page on both Strybok hostnames, `404 LINK_NOT_FOUND`, the custom domain soon gives Cloudflare's own error; Custom Hostnames at Cloudflare no longer lists it; `released_hostnames` has the managed hostname           | —      |
| AD4 | **Activity**; the **Plan** page before and after AD3, and again after the next daily run (03:17 UTC)                                                                                                              | "… deleted the app <name> with 2 links (<hostname>, never given to anyone else)" and the custom domain removed with its app; apps and custom domains one fewer on the Plan page, the month's opens unchanged both times; the app's opens in `deleted_app_opens` of `workspace_daily_opens`                          | —      |
| AD5 | `wrangler d1 execute DB --remote --command "SELECT count(*) FROM links WHERE application_id = '<id>'"`, and the same for every table of `APPLICATION_TABLES`; the workspace's other app, its members and API keys | 0 rows everywhere; the other app's links still open; members and keys unchanged; Workers Logs `application deleted` with the two ids                                                                                                                                                                                | —      |

## Pages in the visitor's language (decision 0046)

> **Results: not executed.** Built and tested against the local Worker only, in Chrome set to
> Ukrainian, English and German; no phone, no in-app browser, and no Ukrainian speaker but the
> author has read the pages. Needs a test link with a title of your own, an application with both
> store URLs, and a phone whose system language you can switch between Ukrainian and English. For
> each row note the phone's, the app's and the browser's language settings: Strybok keeps no
> record of the language a browser sent.

| #   | Scenario                                                                                                                                                                  | Expected                                                                                                                                                                          | Result |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| PL1 | A Ukrainian speaker reads every page: the landing page on iOS and Android (in-app and with "Always show the landing page"), desktop, copy link, 404, 410, the report form | Nothing sounds translated or wrong; mark each sentence to change. The pages whole are in `apps/api/test/__snapshots__/page-languages.test.ts.snap`                                | —      |
| PL2 | Android phone in Ukrainian, app not installed, "Always show the landing page" on: open the link in Chrome; then the phone in English                                      | «Відкрити в застосунку», «Завантажити з Google Play», the link's own title as written; in English "Open in the app", "Get it on Google Play"                                      | —      |
| PL3 | The link inside Instagram and Facebook (iOS and Android) on a phone in Ukrainian; then each app set to another language than the phone                                    | The in-app page in Ukrainian; record which language each app's browser sends (the app's or the phone's), and whether the menu matches «Через меню … відкрийте посилання в Safari» | —      |
| PL4 | iPhone in Ukrainian, "Copy link and get the app" on: open the link in Safari, then with content blockers on                                                               | «Скопіювати посилання й завантажити застосунок» and «Завантажити застосунок без копіювання»; with blockers the page is Ukrainian too, with «Завантажити в App Store»              | —      |
| PL5 | Desktop Chrome with languages German then Ukrainian; then English then Ukrainian; then only Russian                                                                       | Ukrainian (with «Відскануйте код телефоном…» under the code); English; English                                                                                                    | —      |
| PL6 | From a Ukrainian page tap «Поскаржитися на посилання»; send the form with only spaces as the description, then properly                                                   | The form in Ukrainian with the link filled in; «Опишіть, що ви побачили»; «Дякуємо»; the operators' alert as for any report                                                       | —      |
| PL7 | In Ukrainian: a disabled link and a slug that does not exist                                                                                                              | «Посилання недоступне» (410) and «Посилання не знайдено» (404)                                                                                                                    | —      |
| PL8 | VoiceOver and TalkBack on a Ukrainian page whose link title is English                                                                                                    | Record how the English title is read (the page's `lang` is `uk`)                                                                                                                  | —      |

## The dashboard in Ukrainian (decision 0048)

> **Results: not executed.** Built and tested in Chrome against the local Worker with the dev
> sign-in only; not deployed, never tried with Firebase sign-in, in Safari, Firefox, on a phone
> or with a screen reader, and no Ukrainian speaker but the authors has read it. Needs an
> account with a workspace that has an app, a link, a second member and a webhook, the operator
> account, and Chrome whose language list you can change (Settings → Languages).

| #   | Scenario                                                                                                                                                                                      | Expected                                                                                                                                                              | Result |
| --- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| DL1 | A Ukrainian speaker reads every page with the switch on «UA»: login, confirmation screen, overview, apps, Setup, links, a link, analytics, CSV import, every settings page, the operator area | Nothing sounds translated or wrong; mark each sentence to change, with the page. The tables are in `apps/dashboard/src/i18n/uk/`                                      | —      |
| DL2 | A fresh browser profile in English; then Chrome with Ukrainian added below English; then Ukrainian only; then Russian only                                                                    | English; Ukrainian; Ukrainian; English. No flash of the other language on the login page; `<html lang>` matches (DevTools → Elements)                                 | —      |
| DL3 | Signed in, in English: «UA» in the header; reload; open a second tab; sign out                                                                                                                | The page switches at once without a reload; it stays Ukrainian after the reload and in the new tab; the login page after signing out is Ukrainian; «EN» switches back | —      |
| DL4 | In Ukrainian: create a link with a bad URL, a slug that is taken, and a third app on Free                                                                                                     | The form's own words Ukrainian; the API's field messages and the plan's refusal in English, as the API writes them (decision 0048, "What is not")                     | —      |
| DL5 | In Ukrainian: counts of 1, 2, 5, 11 and 21 where the dashboard shows them (selected links, members, rows of a CSV import, days)                                                               | «1 посилання», «2 посилання», «5 посилань», «11 посилань», «21 посилання»; numbers above 999 with a space («25 000»); dates such as «30 лист. 2026 р., 17:04»         | —      |
| DL6 | Firebase sign-in in Ukrainian on production (a throwaway account): sign up, confirm, reset the password, wrong password                                                                       | The pages and messages in Ukrainian; record the language of Firebase's emails (the project's template, decision 0048)                                                 | —      |
| DL7 | Safari with "Block all cookies" (storage refused); Firefox private window                                                                                                                     | The switch works until the page is reloaded; nothing breaks; a Ukrainian browser still gets Ukrainian                                                                 | —      |
| DL8 | VoiceOver on the Ukrainian dashboard: the header, a form with an error, a toast                                                                                                               | Read with Ukrainian pronunciation; the switch is announced as «In English» / «Українською»; record how English app names and link titles are read                     | —      |

## Phones to the web page (decision 0049)

> **Results: not executed.** Built and tested against the local Worker only; never tried on a
> phone. Needs an app with path links on (a route such as `/g/*`), a web page
> (`https://<your site>{path}`) and both boxes of "Phones without the app" ticked; an iPhone and
> an Android phone **without** the app, and one **with** it (a debug build is enough on Android
> when its fingerprint is in the app's settings).

| #   | Scenario                                                                                                               | Expected                                                                                                                                              | Result |
| --- | ---------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| PW1 | On the iPhone and the Android phone without the app, tap `https://<host>/g/test-token` in Messages / Gmail             | Safari or Chrome opens `https://<your site>/g/test-token`, not the store or your default fallback; the app's analytics count a visit on that platform | —      |
| PW2 | The same link inside Instagram (or Facebook) on both phones                                                            | The landing page; its button leads to the web page. On Android "Open in the app" opens the web page without the app and the app with it               | —      |
| PW3 | On the Android phone with the app: tap the link in Gmail                                                               | The app opens on the gallery (App Links verified); nothing goes to the browser                                                                        | —      |
| PW4 | Untick "iPhone and iPad", save, tap the link on the iPhone without the app                                             | The App Store page, or the default fallback when the app has no store URL                                                                             | —      |
| PW5 | After a day of traffic, search Workers Logs (Cloudflare → Workers → strybok-api → Logs) for the token and for `[link]` | No line names the token or a slug; failed requests on link hosts, if any, say `"path":"[link]"`                                                       | —      |

## Secret routes and sealed click records (decision 0050)

> **Results: not executed.** Built and tested against the local Worker only. Needs an app with
> path links on (`/g/*`), "Routes and payload values are secret" ticked, a webhook endpoint you
> control subscribed to `link.clicked` and `link.app_opened`, and for SR2 deferred links on with
> a Google Play store URL and an Android phone without the app.

| #   | Scenario                                                                                                             | Expected                                                                                                                                                                                       | Result |
| --- | -------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| SR1 | Open `https://<host>/g/test-token?id=7` in a desktop browser; compute `printf '%s' '/g/test-token' \| shasum -a 256` | The `link.clicked` your endpoint gets has `"url": null`, `routePath` and `payload` `null`, and `routePathSha256` equal to the computed hash; the dashboard's delivery list shows the same body | —      |
| SR2 | On the Android phone, tap the link, install from Google Play, open the app                                           | The app opens the gallery (`/g/test-token`); your endpoint gets a `link.app_opened` with the same hashes; ask the operator to check that the click record's `link_path` starts with `v1.`      | —      |
| SR3 | Report the link with the "Report abuse" link on its landing page (an Instagram in-app browser shows one)             | The operator area lists the report as `https://<host>/#route-sha256=…`, never the token                                                                                                        | —      |

## Secret links in transit and unsaved settings (decision 0051)

> **Results: not executed.** Built and tested against the local Worker and in Chrome only. ST1
> needs a made-up token, never a real one; ST2 an app on one of the new SDK versions (iOS,
> Android and Kotlin Multiplatform 0.7.0, the others 0.6.0).

| #   | Scenario                                                                                                                                                                                                                                                                                      | Expected                                                                                                                                                                                                                                        | Result |
| --- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| ST1 | With `T=Zz9Yy8Xx7Ww6Vv5Uu4Tt3S`: open `https://<host>/g/$T` with an iPhone User-Agent and send `{"url": "https://<host>/g/$T"}` to `POST /v1/public/resolve`; then search for `$T` in Workers Logs (strybok-api), in D1 (every text column) and in the zone's Security analytics sampled logs | 302 to the web page; the resolve answer with `routePath: "/g/$T"`. `$T` is in none of Strybok's logs or tables; it can be in Cloudflare's sampled logs, as the visit's path (record whether the query string of an old GET resolve shows there) | —      |
| ST2 | An app on a new SDK version opens a gallery link; read the request in a proxy (Proxyman, Charles)                                                                                                                                                                                             | `POST /v1/public/resolve`, no query string, the link only in the JSON body                                                                                                                                                                      | —      |
| UC1 | Setup page: tick a box in "Links without an API call", then change and save "When a link opens in a browser"                                                                                                                                                                                  | The first section keeps the tick and says it is not saved; the bar at the bottom names it                                                                                                                                                       | —      |
| UC2 | With an unsaved change: click "Overview", then "Stay"; click it again, then "Leave"; then make a change and reload                                                                                                                                                                            | "Leave this page?" on the page; Stay keeps everything, Leave goes; the reload gets the browser's own prompt                                                                                                                                     | —      |
| UC3 | Save the section, reload                                                                                                                                                                                                                                                                      | The saved values are there, nothing is marked unsaved                                                                                                                                                                                           | —      |
