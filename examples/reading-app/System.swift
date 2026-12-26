import SwiftUI
import UIKit

// The one visual system. Screens use nothing outside this file.

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex v: UInt32) {
        self.init(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
    }
}

enum Tone {
    static let ground = Color(light: 0xC9D3E6, dark: 0x10131D)
    static let surface = Color(light: 0xDEE5F1, dark: 0x1E2333)
    static let ink = Color(light: 0x171B2C, dark: 0xEEF1F8)
    static let quiet = Color(light: 0x434C66, dark: 0xA3ACC2)
    static let onInk = Color(light: 0xFFFFFF, dark: 0x10131D)
    /// Pages still to read.
    static let paper = Color(light: 0xFFFFFF, dark: 0xDDE2EE)
    static let paperLine = Color(light: 0x8D97B0, dark: 0x8D97B0)
}

/// The color a book's read pages are sprayed with, chosen to match the real cover.
enum Spray: Int, CaseIterable, Identifiable {
    case red, green, blue, amber, pink, violet
    var id: Int { rawValue }
    var name: String { ["Red", "Green", "Blue", "Amber", "Pink", "Violet"][rawValue] }
    var page: Color {
        [Color(light: 0xE8432E, dark: 0xE0523F), Color(light: 0x0E8A62, dark: 0x2A9D76), Color(light: 0x2B57E0, dark: 0x4C74EC),
         Color(light: 0xF0A400, dark: 0xE2A52A), Color(light: 0xD03A8A, dark: 0xD0559A), Color(light: 0x6A45D1, dark: 0x8467DD)][rawValue]
    }
    var cover: Color {
        [Color(light: 0x7E1A0E, dark: 0x96372A), Color(light: 0x06452F, dark: 0x1D6B50), Color(light: 0x142C78, dark: 0x3450A6),
         Color(light: 0x6B4000, dark: 0x94691A), Color(light: 0x6E1246, dark: 0x8F3568), Color(light: 0x2F1C73, dark: 0x57419C)][rawValue]
    }
    /// Text about read pages.
    var text: Color {
        [Color(light: 0x9A2010, dark: 0xF58D7E), Color(light: 0x06553B, dark: 0x5FCBA4), Color(light: 0x1B3CA8, dark: 0x93ADFA),
         Color(light: 0x704300, dark: 0xF0BE5A), Color(light: 0x8C1659, dark: 0xF090C2), Color(light: 0x44289E, dark: 0xB5A0F5)][rawValue]
    }
}

extension Locale {
    /// The app's language with the user's region, so dates agree with the system date picker.
    static let reader: Locale = {
        let now = Locale.current
        guard let language = now.language.languageCode?.identifier, let region = now.region?.identifier else { return now }
        return Locale(identifier: "\(language)_\(region)")
    }()
}

extension Date {
    var short: String { formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(.reader)) }
    var long: String { formatted(.dateTime.day().month(.wide).locale(.reader)) }
}

/// Three sizes: the number, the title, everything else.
extension Font {
    static let number = Font.custom("Superclarendon-Bold", size: 60, relativeTo: .largeTitle)
    static let heading = Font.custom("Superclarendon-Bold", size: 28, relativeTo: .title)
    static let name = Font.custom("Superclarendon-Bold", size: 16, relativeTo: .callout)
    static let strong = Font.system(.callout, weight: .semibold)
    static let plain = Font.system(.callout)
}

enum Gap {
    static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
    static let side: CGFloat = 24
}

enum Corner { static let button: CGFloat = 16, field: CGFloat = 12 }

enum Move {
    /// Pages moving from one side to the other.
    static let pages = Animation.spring(response: 0.7, dampingFraction: 0.82)
    /// Small changes: numbers, selection, messages.
    static let small = Animation.spring(response: 0.3, dampingFraction: 0.9)
    /// The cover falling shut, once per book.
    static let cover = Animation.spring(response: 0.95, dampingFraction: 0.86)
}

struct MainButton: ButtonStyle {
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.strong)
            .multilineTextAlignment(.center)
            .foregroundStyle(on ? Tone.onInk : Tone.quiet)
            .padding(.horizontal, Gap.l).padding(.vertical, Gap.s)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(on ? Tone.ink : Tone.surface, in: .rect(cornerRadius: Corner.button, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Move.small, value: configuration.isPressed)
    }
}

struct SoftButton: ButtonStyle {
    var chosen = false
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.strong).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.5)
            .foregroundStyle(chosen ? Tone.onInk : Tone.ink)
            .padding(.horizontal, Gap.m)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(chosen ? Tone.ink : Tone.surface, in: .rect(cornerRadius: Corner.field, style: .continuous))
            .opacity(on ? (configuration.isPressed ? 0.6 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Move.small, value: configuration.isPressed)
    }
}

/// For whole books: they sink a little under the finger.
struct PressDown: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(Move.small, value: configuration.isPressed)
    }
}
