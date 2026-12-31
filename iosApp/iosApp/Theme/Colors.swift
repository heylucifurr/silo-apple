import SwiftUI

extension Color {
    // MARK: - Core Palette (OLED dark)

    static let weFlixBackground = Color(hex: "#000000")

    /// Barely-visible surface (#0A0A0A)
    static let weFlixSurface = Color(hex: "#0A0A0A")

    /// Surface variant for containers (#0E0F12)
    static let weFlixSurfaceVariant = Color(hex: "#0E0F12")

    /// Surface for elevated containers like episode cards (#15171C)
    static let weFlixSurfaceElevated = Color(hex: "#15171C")

    /// Primary interactive color — same as text (monochrome UI)
    static let weFlixPrimary = Color(hex: "#EDEDED")

    /// Primary text color (#EDEDED)
    static let weFlixOnSurface = Color(hex: "#EDEDED")

    /// Track of an on switch. The monochrome palette would make an on switch
    /// a white knob on a white track, so switches keep the system's dark-mode
    /// green; every other control stays monochrome.
    static let weFlixSwitchOn = Color(hex: "#30D158")

    /// Row background of an inset-grouped list — the system's dark-mode
    /// secondary grouped background, shared by Settings and Downloads.
    static let weFlixGroupedCell = Color(hex: "#1C1C1E")

    // MARK: - Theatre Glass Settings tokens

    /// Deep theatre canvas behind all native Settings surfaces (#060608).
    static let weFlixSettingsCanvas = Color(hex: "#060608")

    /// Single-layer dark translucent glass group fill (white @ 4.5%).
    static let weFlixSettingsGlass = Color.white.opacity(0.045)

    /// Crisp outer border of a Theatre Glass group (white @ 6.8%).
    static let weFlixSettingsGlassBorder = Color.white.opacity(0.068)

    /// 1px top specular highlight hairline on Theatre Glass groups (white @ 9%).
    static let weFlixSettingsGlassSpecular = Color.white.opacity(0.09)

    /// Hairline internal divider between rows inside a glass group (white @ 6%).
    static let weFlixSettingsDivider = Color.white.opacity(0.06)

    /// Primary ink on Theatre Glass surfaces (#F4F4F7).
    static let weFlixSettingsTextPrimary = Color(hex: "#F4F4F7")

    /// Secondary ink on Theatre Glass surfaces (#F4F4F7 @ 76%).
    static let weFlixSettingsTextSecondary = Color(hex: "#F4F4F7").opacity(0.76)

    /// Tertiary caption ink on Theatre Glass surfaces (#F4F4F7 @ 68%).
    static let weFlixSettingsTextTertiary = Color(hex: "#F4F4F7").opacity(0.68)

    /// Neutral off-state switch track on dark glass (white @ 15%).
    static let weFlixSettingsSwitchOff = Color.white.opacity(0.15)

    /// Destructive action ink on Theatre Glass surfaces (#FF453A).
    static let weFlixSettingsDanger = Color(hex: "#FF453A")

    /// Graphite fill behind Settings row icons.
    static let weFlixIconTile = Color(hex: "#3A3A3C")

    /// Orange sampled from the canonical WeFlix wordmark artwork. Reserved for
    /// branded moments such as the storage breakdown.
    static let weFlixBrandOrange = Color(hex: "#FD7403")

    /// Blue sampled from the WeFlix wordmark.
    static let weFlixBrandBlue = Color(hex: "#0034FB")

    /// Red sampled from the WeFlix wordmark.
    static let weFlixBrandRed = Color(hex: "#F50B4F")

    /// Deep blue field behind the mark on the app icon.
    static let weFlixIconField = Color(hex: "#010D9F")

    /// Muted/secondary text — primary at 60% opacity (#99EDEDED)
    static let weFlixSecondaryText = Color(hex: "#99EDEDED")

    /// Quietest label/caption ink — primary at 45% opacity.
    static let weFlixTertiaryText = weFlixOnSurface.opacity(0.45)

    /// Destructive/error container fill (#B00020)
    static let weFlixError = Color(hex: "#B00020")

    /// Focused destructive fill on Apple TV (#D22F3F)
    static let weFlixErrorFocused = Color(hex: "#D22F3F")

    static let weFlixSuccess = Color.green

    /// Canonical emerald watched checkmark badge shared across all card types.
    static let weFlixWatchedBadge = Color(.sRGB, red: 0, green: 0.737, blue: 0.49)

    /// Warning amber (ratings stars)
    static let weFlixWarning = Color(hex: "#FFC107")

    /// Informational status tint (subtitle sync, notices).
    static let weFlixInfoInk = requestSky

    // MARK: - Skyline chrome (guide §4)

    /// Selected-but-unfocused tab/pill capsule fill — `chrome.selected`, white @ 14%
    static let weFlixChromeSelectedFill = Color.white.opacity(0.14)

    /// Inner border of the selected capsule — white @ 10%
    static let weFlixChromeSelectedBorder = Color.white.opacity(0.10)

    /// Resting pill/chip fill — `chrome.unfocused-bg`, white @ 7%
    static let weFlixChromeRestingFill = Color.white.opacity(0.07)

    /// Hairline border on resting pills/chips — white @ 9%
    static let weFlixChromeRestingBorder = Color.white.opacity(0.09)

    /// Anchored dropdown panel fill — `glass.strong`, #16171B @ 86% over blur
    static let weFlixGlassStrong = Color(hex: "#16171B").opacity(0.86)


    // MARK: - Request status dots

    /// The requests UI keeps chips monochrome; these tint only the small
    /// status dot (and match the web app's ribbon palette so both clients
    /// speak one status language). Pending — amber.
    static let requestAmber = Color(hex: "#F59E0B")

    /// Approved / queued / downloading — sky.
    static let requestSky = Color(hex: "#38BDF8")

    /// Completed / in library — emerald.
    static let requestEmerald = Color(hex: "#34D399")

    /// Declined / failed — rose.
    static let requestRose = Color(hex: "#FB7185")

    // MARK: - Semantic Aliases

    static let weFlixOutline = Color.white.opacity(0.12)

    static let weFlixDivider = Color.white.opacity(0.12)

    static let weFlixDisabled = Color(hex: "#4B5563")

    // MARK: - First-run status

    /// Error text and outlines on first-run surfaces.
    static let weFlixErrorInk = Color(hex: "#FF6961")

    /// Attention status (unreachable server, setup needs a look).
    static let weFlixStatusWarning = Color(hex: "#F4C869")

    /// Live/OK status; the same green as `weFlixSwitchOn`.
    static let weFlixStatusLive = weFlixSwitchOn

    /// Text-field caret tint.
    static let weFlixFieldTint = Color(hex: "#0A84FF")

    // MARK: - Personal rating

    /// The viewer's own rating: filled stars, the nudge outline and the
    /// Undo button. The one accent the title page allows.
    static let weFlixRatingStar = Color(hex: "#F5C24B")

    /// Unfilled stars in a rating track.
    static let weFlixRatingStarOutline = Color(hex: "#8B8F99")

    /// Dark glyph ink placed over bright pills (rating Done, focused buttons).
    static let weFlixDarkInk = Color(hex: "#0B0D12")

    /// Fallback hero backdrop tint when artwork has not loaded yet.
    static let weFlixDefaultHeroTint = Color(red: 0.04, green: 0.12, blue: 0.14)

    /// Base dark charcoal behind missing-artwork placeholders.
    static let weFlixArtworkPlaceholder = Color(hex: "#16171C")

    #if os(macOS)
    /// Mac page canvas: one flat charcoal behind every signed-in page.
    static let weFlixPageCanvas = Color(hex: "#1A1A1C")
    #else
    /// Signed-in iOS page canvas behind `WeFlixPageBackdrop`'s washes.
    static let weFlixPageCanvas = Color(hex: "#111111")
    #endif
}
