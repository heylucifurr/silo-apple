# Current work

## Sync with upstream Silo-Server/silo-apple (2026-12-31)

`claude/project-thread-ci8t6q` merges `upstream/main` (`c4ade201`, 143 commits since
`66a39467`) onto `Development` (`8e0ddeb3`). `Development` stays put until Luther has
tested the build.

- **The December sync had dropped custom work.** `49ea4cbf` took upstream's side of the
  Home hero wiring, the menu-driven tab bar, the media-type library roots, the Downloads
  row and the older pairing service names, and left names that would not compile. This
  merge therefore uses `c0b0a899` (the last tree built on a Mac) as the fork's side of
  `iosApp/`, against its own base `3d4d7d1f`, and `Development` for everything else.
- **Method.** Replay the rebrand's token map on the base and on upstream, then run a
  normal three-way merge. About 40 real conflicts remain instead of several hundred.
- **Upstream's new shell is adopted.** Each tab owns its navigation stack and the system
  draws the toolbars. The tab bar still follows the server's `nav.primary_menu`
  (`projectedMainTabDestinations`) with the bundled icons, plus Requests. Pages without a
  tab (Downloads, Calendar, Live TV) open from the profile menu.
- **Coming Soon.** Cards read `anticipated_availability` first and still accept the older
  text in `availability`. The season-count object that upstream now sends there no longer
  fails the row.
- **Verified on Linux:** a syntax parse of every changed Swift file, the plists, and
  `scripts/ci` tests. `check-catalog-text.py` still reports the fork's own English text in
  the hero files, as before.
- **Needs a Mac:** `xcodegen generate`, the iOS build, `WeFlixTests`, a look at the app,
  and the TestFlight upload.

## Sync with upstream Silo-Server/silo-apple (2026-12-08)

`development-sync` (`49ea4cbf`) merges `upstream/main` (`66a39467`, 66 commits since the
2026-11-15 base) onto `Development` (`c0b0a899`). `Development` itself is untouched and
should stay that way until the Mac build passes.

- **The rebrand replay.** An earlier sync learned the rebrand's token map from `272c2e26`;
  this merge derives it from the fork's own tree instead, so it only rewrites names that
  already have a WeFlix counterpart (216 entries), plus the module name upstream's tests
  import and `org.siloserver.silo` → `me.weflix`. It is applied to the whole `iosApp/`
  subtree rather than only the conflicted files, because upstream's new files in this
  window reference the renamed types: 112 files, 1,662 tokens, 29 module imports. Eight new
  upstream `SiloControl*` types are mapped to `WeFlixControl*`, and their new file renamed.
- **66 conflicts:** 56 Swift (upstream's side, then re-branded), the four string catalogs,
  the television app-icon images, `project.yml`, `Info.plist` and
  `OpenSourceLicenses/README.txt`. Upstream's CarPlay scene manifest, its CarPlay test
  exclusion and its AetherEngine revision (`95182699b`) are adopted; the fork's targets,
  `me.weflix` ids, app group, `WEFLIX_*` settings and `WeFlixBuildChannel` /
  `WeFlixSourceURL` keys survive.
- **Catalogs:** the app name is branded in values only. The rule, measured against the
  fork's own catalog, is a plain case-sensitive `Silo` → `WeFlix` inside `"value"` entries;
  keys and comments stay. 3,470 of 3,560 shared English values were already identical, and
  the remaining differences are upstream's newer copy (chiefly the pairing screens' move
  from "TV" to "device"). Two values the fork had missed are branded now.
- **Verified here:** `scripts/ci/check-no-api-v1.sh` and
  `scripts/ci/check-string-localized.sh` pass. `scripts/ci/check-catalog-text.py` reports
  English literals in the fork's own hero files (`PhoneHomeHero.swift`,
  `TVFeaturedHero.swift`, `HomeHeroContent.swift`); those lines are unchanged by the merge,
  so that guard was already failing.
- **Pre-existing, untouched:** committed conflict markers in `fastlane/Fastfile` and
  `scripts/ci/apple-build-metadata.py`.
- **Not verified:** this merge was made on a Windows host with no Xcode and no route to the
  Mac, so no build has run. On the Mac: `xcodegen generate`, then the iOS, tvOS and macOS
  builds and `WeFlixTests`.



## Sync with upstream Silo-Server/silo-apple

`main` is an exact mirror of `upstream/main` again (3d4d7d1f3). The WeFlix
rebrand commit that used to sit on `main` is still reachable from `Development`
and is tagged `backup/weflix-rebrand-main`. Merge commit `e0eae4e2` on
`Development` brings the 40 upstream commits in, and `527e75b5` brings the four
that upstream landed while this work was in flight (the library dock and tab bar
staying steady while audio plays, stacked text subtitles, and a translation
sync). Regenerate the project with `xcodegen generate` after a merge that adds
files.

The rebrand is a mechanical `Silo*` -> `WeFlix*` rewrite of ~800 files plus 55
renames, so upstream's edits to the same lines conflicted 185 times. The merge
resolves them by replaying the rebrand's own token map (learned from
`272c2e26`) onto upstream's side and then re-applying Development's own work:
the Home hero, the shipped server address, the bundled menu icons, the
`AppVisibility` gating, and the Downloads row.

- 170 Swift files resolved mechanically; 15 branding or signing files by hand
  (`project.yml`, `Signing/*.xcconfig`, `macOS-Info.plist`, the plists,
  `fastlane/Fastfile`, `OpenSourceLicenses/README.txt`, the asset catalogs).
- WeFlix identity kept: the four target names, `me.weflix` bundle IDs,
  `DEVELOPMENT_TEAM BRBFXLQ5AW`, `group.me.weflix`, `me.weflix.shared`, the
  WeFlix icons, wordmark and project icon.
- Upstream's work adopted: the string catalogs (13 languages; the app name in
  every *value* is branded, keys are untouched), per-platform
  `InfoPlist.xcstrings`, macOS entitlements (as `WeFlixMac.entitlements`), the
  accounts, i18n and player changes, and the AetherEngine revision bump.
- Contracts left alone: `silo.ticket.*`, `silo.room.v2`,
  `silo.playback-control.v2`, `x-silo-original`, the legacy Bonjour names
  (`_silo._tcp`, `_silopair*`, `_silocast*`), the `silo.hiddenLibraryIds`,
  `silo.titleArt` and `silo.episodeSpoilers` storage prefixes, the `X-Silo-`
  header fallback, and the `Silo Media L.L.C.` notices.
- `/api/v1` still appears only in `ConnectionMonitor.healthPath`;
  `scripts/ci/no-api-v1` guard passes.

### Verification

| # | Check | Result |
| --- | --- | --- |
| 1 | iOS build (scheme WeFlix, iPhone 17 / iOS 27 sim) | pass |
| 2 | tvOS build (scheme WeFlixTV, Apple TV 4K / tvOS 27 sim) | pass |
| 3 | macOS build (scheme WeFlixMac) | pass with `CODE_SIGNING_ALLOWED=NO`; signed builds need a `me.weflix.mac` profile |
| 4 | `WeFlixTests` on the iPhone 17 sim | 4086 tests, 2 failures — both the same test, `AutoDownloadStatusTests.testNextEpisodeCopyUsesRelativeDays`, which passes with `-testRegion US` (this Mac is `en_AU`, so "15 Oct" vs the expected "Oct 15") |
| 5 | iOS archive | `iosApp/build/WeFlix.xcarchive`, 1.3.3 (5), development-signed |
| 6 | tvOS archive | signed archive blocked: the developer account needs the latest Program License Agreement accepted, and no tvOS profile exists yet. `iosApp/build/WeFlixTV-unsigned.xcarchive` builds Release unsigned |
| 7 | Live run against beta.weflix.me | not done: needs a test account |

### The menu-driven tab bars, restored

Upstream's 44 commits deleted the client's primary-menu stack and gave both
shells a fixed tab set, so 1.3.3 (5) showed upstream's tabs where the server's
menu had been. `a610f1e8` brings the stack back (`Navigation/PrimaryMenu.swift`,
`tvOS/Navigation/TVPrimaryMenuProjection.swift`, the menu half of
`UICustomizationPreferences`, and the shells' wiring) and reads
`nav.primary_menu` plus `nav.shortcuts` again.

- iOS: the bar is the menu plus Requests; Mac and TV keep Downloads; the
  category roots carry the bundled Movies/Series/Anime artwork.
- tvOS: roots follow the menu. A pinned library holds its place as its media
  type's tab (upstream removed the dedicated pinned-library root case), and
  Requests stays the top bar's button.
- A media-type root scopes the Libraries screen, keeps its own remembered
  library and opens its picker under its own media type.
- The in-app menu editors remain upstream's screens; the menu is authored in
  the web admin.

### Still open

1. TestFlight upload. `iosApp/build/WeFlix.xcarchive` is 1.3.3 (6),
   development-signed, and `iosApp/build/WeFlixTV-unsigned.xcarchive` is the
   same version, unsigned: Apple refuses to mint a tvOS provisioning profile
   ("Your team has no devices from which to generate a provisioning profile"),
   so the TV half needs a registered device or the CI `match appstore
   --platform tvos` path. Uploading from Organizer also needs an Apple
   Distribution certificate, which this Mac does not have.
2. Runtime pass (sign-in, home, libraries, search, detail, playback,
   subtitles, requests, profiles) against beta.weflix.me, once an account
   exists.

## Coming Soon hero on the native apps

Client repo: **silo-apple** (iOS, iPadOS, tvOS, macOS). `silo-android` is not
checked out on this machine, so Apple only. Branch: `Development`.

Contract and root cause: `docs/integration/coming-soon-hero.md`.

### Hero restyle (Prime card)

The phone hero was a full-bleed band; it is now the Prime-style carousel
**card** the reference calls for.

- Inset 16 from each page edge, max width 720 on a tablet, top corners radius
  20 and square bottom corners, height = width × 0.78.
- Backdrop and trailer both fill and centre-crop. The backdrop stays until the
  clip's layer reports a frame (`AVPlayerLayer.isReadyForDisplay`), then the
  clip crossfades in over 0.3 s.
- `hero_video_url` arrives as a **server-relative path**, so `SectionItem`
  decodes it through the same origin-resolving wrapper as the artwork
  (`@ArtworkURL`). Decoding it as a plain string handed `AVPlayer` a URL with
  no scheme or host, which it refused with `NSURLErrorUnsupportedURL` (-1002);
  the clip then sat at "waiting" with nothing on screen.
- The card's lower 45 % fades to the page colour, so it has no bottom edge; the
  card itself carries no background colour behind its rounded corners.
- Title: the item's clear logo (max 60 % of the card width, max height 64,
  aspect preserved) where the server sends one, else the name at 24 bold over
  two lines, shadowed, with no strip behind it.
- Metadata row: white `COMING SOON` pill (curated titles the library lacks
  only), grey `#3A3A3A` rating pill, runtime in white, year and first genre in
  grey, separated by spacing alone.
- Below it a calendar line with the release date.
- Mute control at the card's top-right: 40 × 40 radius 10, black 45 % with a
  1 pt white-25 % border, inside a 44 pt target, shown while the clip runs.
- Page dots centred: the active slide is an 18 × 6 white pill, the rest 6 × 6 at
  40 % white, 14 below the date line, width animated over 0.2 s.
- The card lasts as long as its clip: while a clip is on screen no timer competes
  with it and the end-of-item notification turns the card. A card with no clip
  (or with Reduce Motion on) turns after 8 s, and a clip that never draws a
  frame gives up after 20 s so a stuck clip cannot hang the carousel.
- The card carries no buttons — a tap anywhere opens the title.

### What changed earlier in this branch

A Home row the server flags `featured` renders as this hero at the top of Home
and is no longer also drawn as a poster row. A curated "Most Anticipated" slide
the library does not own opens its title page instead of the catalog item
detail, so it can never end in "not found".

- **Models** — `SectionItem` gains additive optional `availability`, `tmdbId`,
  `releaseDate`, `heroVideoUrl` plus `isComingSoon`, `comingSoonTmdbId`,
  `comingSoonMediaType`.
- **Routing** — `Route.card(...)` sends a coming-soon card to `.requestDetail`
  (the title page the web uses) and every other card to `.itemDetail`.
- **Home** — the first featured section is lifted to the top; iOS renders
  `PhoneHomeHero` below the header runway, tvOS renders `TVFeaturedHero` over
  the Skyline feed.
- **tvOS** — kept the previous layout and took only the fill/crossfade, the
  45 % fade, the logo, and the mute control's style (rendered as a
  non-focusable indicator; see Questions).
- **macOS** — its existing hero gates Play on `!isComingSoon` and routes More
  Info through `.card`.

### Verification

| # | Check | Result |
| --- | --- | --- |
| 1 | iOS build (scheme WeFlix, iPhone 17 / iOS 27 sim) | pass |
| 2 | tvOS build (scheme WeFlixTV, Apple TV 4K / tvOS 27 sim) | pass |
| 3 | macOS build (scheme WeFlixMac) | pass — `xcodebuild ... build` exits 0 |
| 4 | New warnings vs baseline | none |
| 5 | Existing tests (`WeFlixTests`, iPhone 17 sim, idle) | 3659 tests, 3 failures — all pre-existing and flaky/date-dependent (`CalendarTimeZoneTests` asserts a day that only matches in some weeks; `AsyncImageViewRetryTests` is a timing test). The 4 `PlayerSurfaceLayoutTests` that failed in a contended run pass in isolation. Nothing new in the changed areas |
| 6 | Live hero on the iPhone 17 sim against Luther's server | pass — inset rounded card, filled artwork, logo on "Verity" and text on "Other Mommy", `COMING SOON` + `R` + runtime + year, calendar date, centred pill dots, top-right mute control while the clip runs |
| 7 | Card dissolves into the page, no bottom edge | pass (screenshots) |
| 8 | Trailer plays | pass — item reaches `readyToPlay`, `rate 1.0`, layer `isReadyForDisplay`, no error; consecutive 1.2 s screenshots of the card differ by 25–52 mean channel whereas the rows below stay at 0.00 |
| 8a | Letterboxed clip fills the card | by construction — `AVPlayerLayer.videoGravity = .resizeAspectFill`; the specific reference clip was not replayed |
| 8b | Card lasts as long as the clip | pass — logged clip durations 129.6 s and 106.3 s, and the card turned only at a clip's end (`HEROADV` between the two), never at a fixed 8 s |
| 9 | Mute button inside the card and toggles | inside: pass. Toggling not driven — the tooling here has no tap action |
| 10 | Dots and swipe | dots pass (centred, active pill, count matches). Swipe not driven; the paged `TabView` is unchanged from the previous build |
| 11 | Other rows unchanged | pass — Continue Watching and Trending render as before beneath the card |
| 12 | Side-by-side evidence | `docs/design/hero-after.png` |
| 13 | silo-server `git status` unchanged | pass |

### Questions for Luther

1. **`docs/design/hero-reference-prime.png` is missing.** Only
   `hero-current-android.png` and a pre-existing `hero-after.png` were on disk,
   so the side-by-side pairs the Android reference with the iOS result. The
   earlier Android file is kept as `hero-after-android.png`.
2. **Metadata placement.** The spec puts the metadata row inside the card's
   fade; the Android reference screenshot puts it below the card. I followed
   the spec.
3. **In-library titles.** The spec's item 5 mentions Play "per the existing
   behaviour", but the hero has carried no buttons since the last change, so an
   owned title simply drops the `COMING SOON` pill and shows the calendar date.
4. **Separators and dates.** The metadata uses spacing only (no "·") per the
   spec's wording; the date line follows the user's locale, so it reads
   "7 Oct 2026" here rather than the spec image's "Oct 7, 2026".
5. **tvOS mute.** The TV hero is one composite focus owner and the Siri Remote
   has no mute button, so the mute control is a non-focusable indicator; a real
   toggle needs a second focus target and a reworked focus model.
6. **Requests off.** The coming-soon page is
   `GET /api/v2/requests/detail/...`, which the server refuses while requests
   are disabled. Server-side, out of scope here.
