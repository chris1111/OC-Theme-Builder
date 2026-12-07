import SwiftUI
import AppKit
import Combine

// MARK: - Colour

/// sRGB colour stored as plain numbers so settings can be copied to a background thread.
struct RGB: Equatable {
    var r: Double
    var g: Double
    var b: Double

    init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = r; self.g = g; self.b = b
    }

    init(hex: String) {
        let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
        r = Double((v >> 16) & 0xFF) / 255
        g = Double((v >> 8) & 0xFF) / 255
        b = Double(v & 0xFF) / 255
    }

    /// Main thread only (NSColor conversion).
    init(color: Color) {
        let ns = NSColor(color).usingColorSpace(.sRGB) ?? NSColor.white
        r = Double(ns.redComponent)
        g = Double(ns.greenComponent)
        b = Double(ns.blueComponent)
    }

    func cg(_ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: alpha)
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }

    static let white = RGB(1, 1, 1)
}

// MARK: - Groups

/// Flavour groups. `system` (picker kit + HardDrive/ExtHardDrive) and `macSpecial`
/// (Apple, AppleRecv, AppleTM) are always exported.
enum IconGroup: String, CaseIterable, Identifiable {
    case system, macSpecial, macLegacy, macModern, windows, linux, otherOS, tools

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return NSLocalizedString("System icons (required)", comment: "")
        case .macSpecial: return NSLocalizedString("macOS, Recovery, Time Machine", comment: "")
        case .macLegacy: return NSLocalizedString("macOS 10.4 – 10.15", comment: "")
        case .macModern: return NSLocalizedString("macOS 11 and later", comment: "")
        case .windows: return NSLocalizedString("Windows and versions", comment: "")
        case .linux: return NSLocalizedString("Linux and distributions", comment: "")
        case .otherOS: return NSLocalizedString("Android, BSD, Other", comment: "")
        case .tools: return NSLocalizedString("Tools and drives", comment: "")
        }
    }

    /// Groups the user can switch on or off.
    static let optional: [IconGroup] = [.macLegacy, .macModern, .windows, .linux, .otherOS, .tools]
}

/// Colour families: one custom gradient can replace the default colours of a whole family.
enum ColorFamily: String, CaseIterable, Identifiable {
    case macOS, windows, linux, tools

    var id: String { rawValue }

    var title: String {
        switch self {
        case .macOS: return NSLocalizedString("macOS", comment: "")
        case .windows: return NSLocalizedString("Windows", comment: "")
        case .linux: return NSLocalizedString("Linux and other OS", comment: "")
        case .tools: return NSLocalizedString("Tools and drives", comment: "")
        }
    }

    var defaultChoice: GradientChoice {
        switch self {
        case .macOS: return GradientChoice(custom: false, c1: RGB(hex: "#6aa8ff"), c2: RGB(hex: "#5b3fb0"))
        case .windows: return GradientChoice(custom: false, c1: RGB(hex: "#4fa8ff"), c2: RGB(hex: "#1a46b8"))
        case .linux: return GradientChoice(custom: false, c1: RGB(hex: "#ffd54a"), c2: RGB(hex: "#e0731c"))
        case .tools: return GradientChoice(custom: false, c1: RGB(hex: "#6b7489"), c2: RGB(hex: "#232838"))
        }
    }
}

struct GradientChoice: Equatable {
    var custom: Bool
    var c1: RGB
    var c2: RGB
}

/// Background size presets. OpenCanopy draws the background centred and does not scale it,
/// so the image must be at least as large as the screen to cover it.
struct BackgroundPreset: Identifiable, Hashable {
    let w: Int
    let h: Int
    let note: String        // English key, localised when shown

    var id: String { "\(w)x\(h)" }

    static let all: [BackgroundPreset] = [
        .init(w: 7680, h: 2880, note: "All screens up to 5K (recommended)"),
        .init(w: 7680, h: 4320, note: "All screens, 8K (largest file)"),
        .init(w: 1280, h: 800, note: "WXGA"),
        .init(w: 1366, h: 768, note: "HD laptops"),
        .init(w: 1440, h: 900, note: "WXGA+"),
        .init(w: 1600, h: 900, note: "HD+"),
        .init(w: 1680, h: 1050, note: "WSXGA+"),
        .init(w: 1920, h: 1080, note: "Full HD"),
        .init(w: 1920, h: 1200, note: "WUXGA"),
        .init(w: 2560, h: 1080, note: "Ultra-wide 21:9"),
        .init(w: 2560, h: 1440, note: "QHD"),
        .init(w: 2560, h: 1600, note: "WQXGA"),
        .init(w: 2880, h: 1800, note: "Retina 15\""),
        .init(w: 3024, h: 1964, note: "Retina 14\""),
        .init(w: 3440, h: 1440, note: "Ultra-wide QHD"),
        .init(w: 3456, h: 2234, note: "Retina 16\""),
        .init(w: 3840, h: 1600, note: "Ultra-wide 24:10"),
        .init(w: 3840, h: 2160, note: "4K UHD"),
        .init(w: 4096, h: 2304, note: "Retina 4K 21.5\""),
        .init(w: 4480, h: 2520, note: "Retina 4.5K 24\""),
        .init(w: 5120, h: 1440, note: "Super ultra-wide 32:9"),
        .init(w: 5120, h: 2160, note: "Ultra-wide 5K2K"),
        .init(w: 5120, h: 2880, note: "5K"),
        .init(w: 6016, h: 3384, note: "6K"),
        .init(w: 7680, h: 2160, note: "Dual 4K 32:9"),
    ]
}

/// How the background size is chosen.
enum BackgroundSizeMode: String, CaseIterable, Identifiable {
    case preset, screen, custom
    var id: String { rawValue }
}

// MARK: - Settings

struct ThemeSettings {
    // Theme
    var packName = "chris1111"
    var themeName = "Aurora"

    // Style
    var cornerRadius: Double = 26          // 0 = square, 54 = circle (tile is 108 px)
    var gloss: Double = 1                   // 0 ... 1.5
    var shadow = true
    var border = true
    var singleColor = false
    var single = GradientChoice(custom: true, c1: RGB(hex: "#6aa8ff"), c2: RGB(hex: "#5b3fb0"))
    var families: [ColorFamily: GradientChoice] = [:]

    // Text
    var fontFamily = "Helvetica Neue"
    var showCaptions = true                 // small upper caption: "macOS", "LINUX", ...
    var showNames = true                    // version names and glyph labels
    var textColor = RGB.white

    // Picker kit
    var accent = RGB(hex: "#7ee3ff")
    var buttonColor = RGB.white
    var selectionOpacity: Double = 0.13

    // Flavours
    var include: Set<IconGroup> = Set(IconGroup.allCases)
    var includeExternal = true

    // Background
    var includeBackground = true
    var bgMode = BackgroundSizeMode.preset
    var bgPreset = BackgroundPreset.all[0]
    var bgCustomWidth = 7680
    var bgCustomHeight = 2880
    var bgScreen = CGSize(width: 1920, height: 1080)     // filled from NSScreen on the main thread
    var bgBase = RGB(hex: "#070b18")
    var bgAurora1 = RGB(hex: "#1fb8a6")
    var bgAurora2 = RGB(hex: "#6b4fe0")
    var bgIntensity: Double = 1
    var bgImage: CGImage? = nil

    // Icons replaced by the user (drag and drop), by icon name
    var overrides: [String: CGImage] = [:]
    var shapeCustomIcons = true             // give replaced boot entry icons the tile shape

    static let maxBackgroundSide = 16384

    /// Final background size in pixels (same image for ic07 and ic13).
    var backgroundSize: CGSize {
        let wh: (Int, Int)
        switch bgMode {
        case .preset: wh = (bgPreset.w, bgPreset.h)
        case .screen: wh = (Int(bgScreen.width), Int(bgScreen.height))
        case .custom: wh = (bgCustomWidth, bgCustomHeight)
        }
        let (w, h) = wh
        let m = ThemeSettings.maxBackgroundSide
        return CGSize(width: min(max(w, 320), m), height: min(max(h, 240), m))
    }
}

final class SettingsModel: ObservableObject {
    @Published var s = ThemeSettings()

    static let fontFamilies: [String] = NSFontManager.shared.availableFontFamilies.sorted()

    static var defaultFont: String {
        fontFamilies.contains("Fira Sans") ? "Fira Sans" : "Helvetica Neue"
    }

    /// Pixel size of the main screen (main thread).
    static var screenPixels: CGSize {
        guard let sc = NSScreen.main else { return CGSize(width: 1920, height: 1080) }
        let f = sc.frame.size, k = sc.backingScaleFactor
        return CGSize(width: (f.width * k).rounded(), height: (f.height * k).rounded())
    }

    init() {
        s.fontFamily = Self.defaultFont
        s.bgScreen = Self.screenPixels
    }

    func resetToDefaults() {
        var n = ThemeSettings()
        n.fontFamily = Self.defaultFont
        n.bgScreen = Self.screenPixels
        s = n
    }

    // Bindings used by the settings pane

    func color(_ keyPath: WritableKeyPath<ThemeSettings, RGB>) -> Binding<Color> {
        Binding(get: { self.s[keyPath: keyPath].color },
                set: { self.s[keyPath: keyPath] = RGB(color: $0) })
    }

    func includes(_ group: IconGroup) -> Binding<Bool> {
        Binding(get: { self.s.include.contains(group) },
                set: { on in
                    if on { self.s.include.insert(group) } else { self.s.include.remove(group) }
                })
    }

    func familyCustom(_ f: ColorFamily) -> Binding<Bool> {
        Binding(get: { self.s.families[f]?.custom ?? false },
                set: { on in
                    var g = self.s.families[f] ?? f.defaultChoice
                    g.custom = on
                    self.s.families[f] = g
                })
    }

    func familyColor(_ f: ColorFamily, second: Bool) -> Binding<Color> {
        Binding(get: {
                    let g = self.s.families[f] ?? f.defaultChoice
                    return (second ? g.c2 : g.c1).color
                },
                set: { c in
                    var g = self.s.families[f] ?? f.defaultChoice
                    if second { g.c2 = RGB(color: c) } else { g.c1 = RGB(color: c) }
                    self.s.families[f] = g
                })
    }
}
