import SwiftUI

/// App-wide default `ButtonStyle` that suppresses the tvOS system focus
/// treatment (the large white "slab" halo SwiftUI paints around focused
/// buttons). Applied at the window root so every `Button` that does not
/// explicitly set its own style renders as just its label, with a quiet
/// press-scale tick — no stray focus chrome leaking in.
///
/// Individual components that need their own focus visuals should opt in
/// with a locally-scoped `ButtonStyle` (e.g. `TVPillButtonStyle`, or the
/// invisible focus host behind `TVCircleActionButton`) — never with
/// `.buttonStyle(.plain)` on tvOS,
/// which still triggers the system highlight on `Button` bounds.
struct WeFlixFlatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: WeFlixTheme.fastDuration), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == WeFlixFlatButtonStyle {
    /// App-wide flat style that does not add any platform focus chrome.
    static var weFlixFlat: WeFlixFlatButtonStyle { .init() }
}

// MARK: - Ghost chip button style (shared)

/// Translucent pill with a focus-aware outline for secondary utility actions
/// (Sign Out, Cancel).
struct GhostChipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        GhostChipBody(configuration: configuration)
    }
}

private struct GhostChipBody: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isFocused) private var isFocused

    var body: some View {
        configuration.label
            .foregroundStyle(isFocused ? Color.weFlixBackground : Color.white.opacity(0.75))
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(
                Capsule().fill(
                    isFocused ? Color.white : Color.white.opacity(0.08)
                )
            )
            .overlay(
                Capsule().stroke(
                    isFocused ? Color.clear : Color.white.opacity(0.22),
                    lineWidth: 1
                )
            )
            .scaleEffect(isFocused ? 1.04 : 1.0)
            .opacity(configuration.isPressed ? 0.75 : 1.0)
            #if os(tvOS)
            .focusEffectDisabled()
            #endif
            .animation(.easeOut(duration: WeFlixTheme.fastDuration), value: isFocused)
    }
}

// MARK: - Primary & Secondary Action Button Styles

// These styles serve tvOS focus appearance and the pre-Liquid-Glass iOS 18
// fallback. iOS/macOS 26+ continue to use native glass through the routing
// helpers below.

/// Primary action button — filled pill with dark text. At rest the pill is
/// a dimmed white so focus can brighten it to solid white; on tvOS focus
/// also adds a scale + glow so the button is distinguishable even when
/// surrounded by other white-ish surfaces (e.g. focused text fields).
struct WeFlixPrimaryButtonStyle: ButtonStyle {
    var isLoading: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonBody(configuration: configuration, isLoading: isLoading)
    }
}

private struct PrimaryButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let isLoading: Bool
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            if isLoading {
                ProgressView()
                    .tint(Color.weFlixBackground)
                    .scaleEffect(0.8)
            }
            configuration.label
        }
        .font(.weFlixSubheadline)
        .foregroundStyle(Color.weFlixBackground)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
        .background(
            Capsule().fill(
                isLoading ? Color.weFlixOnSurface.opacity(0.6)
                : isFocused ? Color.weFlixOnSurface
                : Color.weFlixOnSurface.opacity(0.72)
            )
        )
        .overlay(
            Capsule().stroke(
                isFocused ? Color.white : Color.clear,
                lineWidth: isFocused ? 4 : 0
            )
        )
        .overlay {
            #if os(tvOS)
            if isFocused {
                Capsule()
                    .stroke(Color.white.opacity(0.36), lineWidth: 7)
                    .padding(-6)
                    .blur(radius: 6)
            }
            #endif
        }
        .scaleEffect(isFocused && !reduceMotion ? 1.055 : 1.0)
        .shadow(
            color: isFocused ? Color.weFlixOnSurface.opacity(0.48) : .clear,
            radius: isFocused ? 24 : 0,
            y: isFocused ? 8 : 0
        )
        .opacity(configuration.isPressed ? 0.8 : 1.0)
        #if os(tvOS)
        .focusEffectDisabled()
        #endif
        .animation(.easeInOut(duration: WeFlixTheme.fastDuration), value: configuration.isPressed)
        .animation(WeFlixTheme.springAnimation, value: isFocused)
    }
}

/// Secondary action button — outlined pill.
struct WeFlixSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SecondaryButtonBody(configuration: configuration)
    }
}

private struct SecondaryButtonBody: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .font(.weFlixSubheadline)
            .foregroundStyle(isFocused ? Color.weFlixBackground : Color.weFlixOnSurface)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(
                Capsule()
                    .fill(isFocused ? Color.weFlixOnSurface.opacity(0.96) : Color.clear)
            )
            .overlay(
                Capsule().stroke(
                    isFocused ? Color.white : Color.white.opacity(0.3),
                    lineWidth: isFocused ? 3 : 1.5
                )
            )
            .scaleEffect(isFocused && !reduceMotion ? 1.045 : 1.0)
            .shadow(
                color: isFocused ? Color.weFlixOnSurface.opacity(0.36) : .clear,
                radius: isFocused ? 18 : 0,
                y: isFocused ? 6 : 0
            )
            .opacity(configuration.isPressed ? 0.7 : 1.0)
            #if os(tvOS)
            .focusEffectDisabled()
            #endif
            .animation(.easeOut(duration: WeFlixTheme.fastDuration), value: configuration.isPressed)
            .animation(WeFlixTheme.springAnimation, value: isFocused)
    }
}

// MARK: - WeFlix Button Style Routing

extension View {
    /// Primary action button: native Liquid Glass on iOS/macOS 26+, the
    /// established WeFlix style on iOS 18, and focus-reactive WeFlix
    /// chrome on tvOS.
    @ViewBuilder
    func weFlixPrimaryButton(isLoading: Bool = false) -> some View {
        #if os(tvOS)
        self.buttonStyle(WeFlixPrimaryButtonStyle(isLoading: isLoading))
        #elseif os(iOS)
        if #available(iOS 26.0, *) {
            modernWeFlixPrimaryButton(isLoading: isLoading)
        } else {
            self.buttonStyle(WeFlixPrimaryButtonStyle(isLoading: isLoading))
        }
        #else
        modernWeFlixPrimaryButton(isLoading: isLoading)
        #endif
    }

    /// Secondary action button: native glass on iOS/macOS, `WeFlixSecondaryButtonStyle`
    /// on tvOS.
    @ViewBuilder
    func weFlixSecondaryButton() -> some View {
        #if os(tvOS)
        self.buttonStyle(WeFlixSecondaryButtonStyle())
        #elseif os(iOS)
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(WeFlixSecondaryButtonStyle())
        }
        #else
        self.buttonStyle(.glass)
        #endif
    }

    @available(iOS 26.0, macOS 26.0, *)
    private func modernWeFlixPrimaryButton(isLoading: Bool) -> some View {
        // `.glassProminent` can't take the in-flight state, so surface it the
        // only way a modifier can: disable the button and overlay a spinner.
        self
            .buttonStyle(.glassProminent)
            .tint(.weFlixOnSurface)
            .foregroundStyle(Color.weFlixBackground)
            .disabled(isLoading)
            .overlay {
                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(Color.weFlixBackground)
                }
            }
    }

    func weFlixInputChrome(isFocused: Bool) -> some View {
        self
            .background(WeFlixInputBackground(isFocused: isFocused))
            .scaleEffect(isFocused ? 1.02 : 1.0)
            .shadow(
                color: isFocused ? Color.weFlixOnSurface.opacity(0.22) : .clear,
                radius: isFocused ? 18 : 0,
                y: 0
            )
            // On tvOS the system paints a bright white platter under the
            // TextField when it gains focus, which completely hides our dark
            // fill + placeholder. Suppressing it lets WeFlixInputBackground
            // carry focus via the fill/stroke change instead.
            #if os(tvOS)
            .focusEffectDisabled()
            #endif
            .animation(WeFlixTheme.springAnimation, value: isFocused)
    }
}

// MARK: - WeFlix Text Field Style

private struct WeFlixInputBackground: View {
    let isFocused: Bool

    var body: some View {
        // At-rest stroke bumped to 22% so the field boundary reads clearly
        // against pure black auth canvases. `weFlixOutline` (12%) is
        // tuned for dividers and was too faint here.
        let strokeColor: Color = isFocused ? .weFlixOnSurface : Color.white.opacity(0.22)
        let strokeWidth: CGFloat = isFocused ? 3 : 1.5
        // Slightly elevated fill gives the field a visible silhouette on
        // pure-black backgrounds without washing it into the focus
        // platter when tvOS lights the field up.
        let fillColor: Color = .weFlixSurfaceElevated

        RoundedRectangle(cornerRadius: WeFlixTheme.cornerRadius)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: WeFlixTheme.cornerRadius)
                    .stroke(strokeColor, lineWidth: strokeWidth)
            )
    }
}

/// Dark-themed text field with rounded surface background.
struct WeFlixTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        WeFlixTextFieldBody(configuration: configuration)
    }
}

private struct WeFlixTextFieldBody<Label: View>: View {
    let configuration: TextField<Label>
    // `\.isFocused` stays false here: it reports a focused ancestor, and the
    // field itself takes focus. Only tvOS changes the field's look with focus.
    @FocusState private var isFocused: Bool

    var body: some View {
        configuration
            #if os(tvOS)
            .focused($isFocused)
            #endif
            .font(.weFlixBody)
            // tvOS renders an unavoidable bright-white focus platter under
            // any focused TextField (`.focusEffectDisabled()` doesn't
            // suppress it for text fields the way it does for Buttons).
            // Rather than fight the platform, flip the text color to dark
            // on focus so the typed value reads black-on-white instead of
            // white-on-white.
            .foregroundStyle(textColor)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .weFlixInputChrome(isFocused: isFocused)
            .tint(isFocused ? .weFlixBackground : .weFlixOnSurface)
    }

    private var textColor: Color {
        #if os(tvOS)
        isFocused ? .weFlixBackground : .weFlixOnSurface
        #else
        .weFlixOnSurface
        #endif
    }
}
