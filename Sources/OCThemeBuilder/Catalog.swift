import CoreGraphics
import Foundation

/// One .icns file of the theme.
struct IconSpec {
    let name: String
    let group: IconGroup
    let family: ColorFamily?
    let isKit: Bool             // picker kit (Selector, Cursor, ...), not a boot entry
    let isExternal: Bool        // Ext<Flavour>, follows the "external variants" switch
    let design: CGSize          // drawing space = 1x size in pixels
    let pixels1x: CGSize        // ic07
    let pixels2x: CGSize        // ic13
    let draw: (Painter) -> Void
}

enum Catalog {

    // MARK: Builders

    private static func entry(_ name: String, _ group: IconGroup, _ family: ColorFamily?,
                              external: Bool = false, _ draw: @escaping (Painter) -> Void) -> IconSpec {
        let d = CGSize(width: 128, height: 128)
        return IconSpec(name: name, group: group, family: family, isKit: false, isExternal: external,
                        design: d, pixels1x: d, pixels2x: CGSize(width: 256, height: 256), draw: draw)
    }

    private static func kit(_ name: String, _ w: CGFloat, _ h: CGFloat, _ draw: @escaping (Painter) -> Void) -> IconSpec {
        let d = CGSize(width: w, height: h)
        return IconSpec(name: name, group: .system, family: nil, isKit: true, isExternal: false,
                        design: d, pixels1x: d, pixels2x: CGSize(width: w * 2, height: h * 2), draw: draw)
    }

    private static func m(_ d: String, width: CGFloat = 4.5, alpha: CGFloat = 1) -> Painter.Mark {
        Painter.m(d, width: width, alpha: alpha)
    }

    private static func shape(_ p: CGPath, width: CGFloat = 4.5) -> Painter.Mark {
        Painter.Mark(path: p, width: width)
    }

    // MARK: Full list (filtered by the settings)

    static func all(_ s: ThemeSettings) -> [IconSpec] {
        var list = kitIcons() + entries()
        if s.includeBackground { list.append(background(s)) }
        return list.filter { spec in
            if spec.group == .system { return true }
            if spec.isExternal && !s.includeExternal { return false }
            if spec.group == .macSpecial { return true }
            return s.include.contains(spec.group)
        }
    }

    // MARK: macOS

    private static let macOS: [(String, String, String, String, String)] = [
        ("Apple10_4", "10.4", "Tiger", "#f7a541", "#c2561a"),
        ("Apple10_5", "10.5", "Leopard", "#9b7fd4", "#4b2f8a"),
        ("Apple10_6", "10.6", "Snow Leopard", "#9fd6f2", "#3a7fb8"),
        ("Apple10_7", "10.7", "Lion", "#f2c063", "#a8661c"),
        ("Apple10_8", "10.8", "Mountain Lion", "#8aa6d8", "#33457f"),
        ("Apple10_9", "10.9", "Mavericks", "#4fc3c8", "#145e7a"),
        ("Apple10_10", "10.10", "Yosemite", "#7fcf8a", "#2a6f9e"),
        ("Apple10_11", "10.11", "El Capitan", "#a2a9b8", "#3c4658"),
        ("Apple10_12", "10.12", "Sierra", "#9ec4ff", "#4a5fd1"),
        ("Apple10_13", "10.13", "High Sierra", "#62d0c0", "#1d6a8c"),
        ("Apple10_14", "10.14", "Mojave", "#f0a35e", "#5a2e6e"),
        ("Apple10_15", "10.15", "Catalina", "#6aa8ff", "#5b3fb0"),
        ("Apple11", "11", "Big Sur", "#ff8f70", "#7a3fc4"),
        ("Apple12", "12", "Monterey", "#e36bd2", "#4e3bc7"),
        ("Apple13", "13", "Ventura", "#ffb347", "#d14a2a"),
        ("Apple14", "14", "Sonoma", "#6fe0a8", "#1c7a8a"),
        ("Apple15", "15", "Sequoia", "#ff7a59", "#a8233a"),
        ("Apple26", "26", "Tahoe", "#5fd3ff", "#2c5bd6"),
        ("Apple27", "27", "", "#8f8cff", "#3a2f9e"),
    ]

    private static func entries() -> [IconSpec] {
        var list: [IconSpec] = []

        // macOS versions (OpenCore adds Apple<major> automatically when OC_ATTR_USE_FLAVOUR_ICON is set)
        for (name, ver, label, c1, c2) in macOS {
            let group: IconGroup = name.hasPrefix("Apple10_") ? .macLegacy : .macModern
            list.append(entry(name, group, .macOS) { $0.versioned("macOS", ver, label, c1, c2) })
        }

        let apple: (Painter) -> Void = { p in
            p.tile("#6aa8ff", "#5b3fb0")
            p.text("macOS", x: 64, y: 58, size: 30, weight: 700)
            p.stroke(Shapes.path("M38 74 H90"), p.s.textColor.cg(0.6), width: 2.5)
        }
        list.append(entry("Apple", .macSpecial, .macOS, apple))
        list.append(entry("ExtApple", .macSpecial, .macOS, external: true) { apple($0); $0.badge(.external) })

        let recovery: (Painter) -> Void = { p in
            p.tile("#ffb347", "#c2561a")
            p.text("macOS", x: 64, y: 52, size: 26, weight: 700)
            if p.s.showNames { p.text("Recovery", x: 64, y: 74, size: 13, weight: 600, alpha: 0.9, spacing: 1) }
            p.badge(.recovery)
        }
        list.append(entry("AppleRecv", .macSpecial, .macOS, recovery))
        list.append(entry("ExtAppleRecv", .macSpecial, .macOS, external: true) { recovery($0); $0.badge(.external) })

        let timeMachine: (Painter) -> Void = { p in
            p.tile("#4cc38a", "#16605a")
            p.text("macOS", x: 64, y: 52, size: 26, weight: 700)
            if p.s.showNames { p.text("Time Machine", x: 64, y: 74, size: 12, weight: 600, alpha: 0.9, spacing: 0.5) }
            p.badge(.timeMachine)
        }
        list.append(entry("AppleTM", .macSpecial, .macOS, timeMachine))
        list.append(entry("ExtAppleTM", .macSpecial, .macOS, external: true) { timeMachine($0); $0.badge(.external) })

        // Windows
        let winGlyph = [shape(Shapes.rect(34, 30, 60, 46, 6)), m("M34 42 H94")]
        list.append(entry("Windows", .windows, .windows) { $0.glyph("#4fa8ff", "#1a46b8", winGlyph, label: "Windows") })
        list.append(entry("ExtWindows", .windows, .windows, external: true) {
            $0.glyph("#4fa8ff", "#1a46b8", winGlyph, label: "Windows"); $0.badge(.external)
        })
        for (name, ver) in [("Windows11", "11"), ("Windows10", "10"), ("Windows8_1", "8.1"), ("Windows8", "8"), ("Windows7", "7")] {
            list.append(entry(name, .windows, .windows) { $0.versioned("Windows", ver, "", "#4fa8ff", "#1a46b8") })
        }

        // Linux
        let linux: (Painter) -> Void = { p in
            p.tile("#ffd54a", "#e0731c")
            p.text("Linux", x: 64, y: 70, size: 32, weight: 700)
        }
        list.append(entry("Linux", .linux, .linux, linux))
        list.append(entry("ExtLinux", .linux, .linux, external: true) { linux($0); $0.badge(.external) })
        let distros: [(String, String, String, String)] = [
            ("Ubuntu", "Ubuntu", "#ff8a4c", "#77216f"),
            ("Debian", "Debian", "#e8436b", "#7a0f2e"),
            ("Fedora", "Fedora", "#5f8fe0", "#1c2f6e"),
            ("Arch", "Arch", "#4fc3f7", "#1565c0"),
            ("Mint", "Mint", "#9be15d", "#2e8b57"),
            ("PopOS", "Pop!_OS", "#56d6d6", "#3a4a8c"),
            ("Manjaro", "Manjaro", "#5fd38d", "#1f6f50"),
            ("openSUSE", "openSUSE", "#8ee07a", "#2f7a3a"),
            ("Kali", "Kali", "#5d7fe8", "#121a3e"),
            ("Gentoo", "Gentoo", "#b8a6e6", "#4b3d7a"),
            ("elementaryOS", "elementary", "#9fb3c8", "#3d4f66"),
            ("Zorin", "Zorin", "#4fc3ff", "#1a5fa8"),
        ]
        for (name, label, c1, c2) in distros {
            list.append(entry(name, .linux, .linux) { $0.named("LINUX", label, c1, c2) })
        }

        // Other operating systems
        list.append(entry("Android", .otherOS, .linux) { $0.named("OS", "Android", "#9be15d", "#2a7a3a") })
        list.append(entry("BSD", .otherOS, .linux) { $0.named("UNIX", "BSD", "#ff6b6b", "#8a1c2a") })
        list.append(entry("FreeBSD", .otherOS, .linux) { $0.named("BSD", "FreeBSD", "#ff6b6b", "#8a1c2a") })
        list.append(entry("Other", .otherOS, .tools) {
            $0.glyph("#9aa6bf", "#3b4459",
                     [m("M50 44 A14 14 0 1 1 68 57 Q64 60 64 66 V70"), shape(Shapes.circle(64, 84, 1.5), width: 5)],
                     label: "Other")
        })

        // Drives (HardDrive and ExtHardDrive are mandatory)
        let silver = ("#c9d1de", "#5d6880")
        let drive: (Painter) -> [Painter.Mark] = { p in
            var led = Painter.Mark(path: Shapes.circle(86, 72, 1.5), width: 5)
            led.color = p.s.accent
            return [shape(Shapes.rect(28, 40, 72, 40, 9)), m("M28 64 H100"), led]
        }
        list.append(entry("HardDrive", .system, .tools) { $0.glyph(silver.0, silver.1, drive($0), label: "Disk") })
        list.append(entry("ExtHardDrive", .system, .tools) {
            $0.glyph(silver.0, silver.1, drive($0), label: "External"); $0.badge(.external)
        })
        let disc = [shape(Shapes.circle(64, 58, 30)), shape(Shapes.circle(64, 58, 8)),
                    m("M80 44 A20 20 0 0 1 84 58", width: 3, alpha: 0.6)]
        list.append(entry("OpticalDrive", .tools, .tools) { $0.glyph(silver.0, silver.1, disc, label: "Optical") })
        list.append(entry("ExtOpticalDrive", .tools, .tools, external: true) {
            $0.glyph(silver.0, silver.1, disc, label: "Optical"); $0.badge(.external)
        })
        list.append(entry("SdCard", .tools, .tools) {
            $0.glyph("#8fb4e8", "#2c4a80",
                     [m("M44 30 H76 L86 40 V84 Q86 88 82 88 H46 Q42 88 42 84 V32 Q42 30 44 30 Z"),
                      m("M52 32 V42 M60 32 V42 M68 32 V42")], label: "SD Card")
        })

        // Tools
        let graphite = ("#6b7489", "#232838")
        list.append(entry("Tool", .tools, .tools) {
            $0.glyph(graphite.0, graphite.1,
                     [m("M78 34 A14 14 0 0 0 62 52 L38 76 A5.5 5.5 0 0 0 46 84 L70 60 A14 14 0 0 0 88 44 L80 50 L72 48 L70 40 Z")],
                     label: "Tool")
        })
        list.append(entry("Shell", .tools, .tools) { p in
            p.tile("#2b3245", "#0c0f18")
            p.stroke(Shapes.path("M34 48 L48 60 L34 72"), p.s.accent.cg(), width: 5)
            p.stroke(Shapes.path("M56 74 H84"), p.s.textColor.cg(), width: 5)
            if p.s.showNames { p.text("Shell", x: 64, y: 101, size: 13, weight: 600, alpha: 0.9, spacing: 1.5) }
        })
        let chip = [shape(Shapes.rect(42, 36, 44, 44, 7)),
                    m("M52 36 V28 M64 36 V28 M76 36 V28 M52 80 V88 M64 80 V88 M76 80 V88 M42 48 H34 M42 68 H34 M86 48 H94 M86 68 H94")]
        list.append(entry("NVRAMTool", .tools, .tools) { $0.glyph("#8a7cf0", "#2d2470", chip, label: "NVRAM") })
        list.append(entry("ResetNVRAM", .tools, .tools) {
            $0.glyph("#8a7cf0", "#2d2470",
                     chip + [m("M70 52 A8 8 0 1 0 72 62", width: 3.5), m("M72 46 V53 H65", width: 3.5)],
                     label: "Reset NVRAM")
        })
        let shield = m("M64 28 L88 37 V56 Q88 76 64 88 Q40 76 40 56 V37 Z")
        list.append(entry("ToggleSIP", .tools, .tools) { $0.glyph("#7d8bb0", "#2a3352", [shield], label: "SIP") })
        list.append(entry("ToggleSIP_Enabled", .tools, .tools) {
            $0.glyph("#4cd49a", "#145c48", [shield, m("M53 58 L61 66 L76 50")], label: "SIP On")
        })
        list.append(entry("ToggleSIP_Disabled", .tools, .tools) {
            $0.glyph("#ff7a6b", "#7a1f2a", [shield, m("M55 49 L73 67 M73 49 L55 67")], label: "SIP Off")
        })
        list.append(entry("FirmwareSettings", .tools, .tools) {
            var knobs: [Painter.Mark] = []
            for (x, y) in [(CGFloat(52), CGFloat(42)), (78, 60), (60, 78)] {
                var k = Painter.Mark(path: Shapes.circle(x, y, 6))
                k.fillTile = true
                knobs.append(k)
            }
            $0.glyph(graphite.0, graphite.1, [m("M36 42 H92 M36 60 H92 M36 78 H92")] + knobs, label: "Firmware")
        })
        list.append(entry("NetworkBoot", .tools, .tools) {
            $0.glyph("#4fd1c5", "#1d4f7a",
                     [shape(Shapes.circle(64, 58, 28)), shape(Shapes.ellipse(64, 58, 12, 28)),
                      m("M36 58 H92 M40 44 H88 M40 72 H88", width: 3.5)], label: "Network")
        })
        list.append(entry("MemTest", .tools, .tools) {
            $0.glyph("#5fbf7f", "#1e5a3a",
                     [shape(Shapes.rect(28, 42, 72, 28, 4)), m("M38 50 V62 M50 50 V62 M62 50 V62 M74 50 V62 M86 50 V62"),
                      m("M28 76 H100 M36 76 V82 M46 76 V82 M56 76 V82 M66 76 V82 M76 76 V82 M86 76 V82 M94 76 V82", width: 3)],
                     label: "MemTest")
        })
        list.append(entry("Bootloader", .tools, .tools) {
            $0.glyph(graphite.0, graphite.1, [m("M44 74 L64 54 L84 74"), m("M44 54 L64 34 L84 54", alpha: 0.55)],
                     label: "Bootloader")
        })
        list.append(entry("Grub", .tools, .tools) { $0.named("BOOT", "GRUB", graphite.0, graphite.1) })
        return list
    }

    // MARK: Picker kit (sizes follow OpenCanopy GuiApp.h / GuiApp.c)

    private static func kitIcons() -> [IconSpec] {
        let dark = Painter.dark
        var list: [IconSpec] = []

        // Selected: exactly 144 x 144 (BOOT_SELECTOR_BACKGROUND_DIMENSION)
        list.append(kit("Selected", 144, 144) { p in
            let box = Shapes.rect(4, 2, 136, 136, 32)
            p.fill(box, p.s.buttonColor.cg(CGFloat(p.s.selectionOpacity)))
            p.ctx.saveGState()
            p.ctx.addPath(Shapes.rect(4, 2, 136, 68, 32))
            p.ctx.clip()
            p.ctx.drawLinearGradient(Painter.gradient([(0, p.s.buttonColor.cg(0.14)), (1, p.s.buttonColor.cg(0))]),
                                     start: CGPoint(x: 0, y: 2), end: CGPoint(x: 0, y: 70), options: [])
            p.ctx.restoreGState()
            p.stroke(box, p.s.buttonColor.cg(0.45), width: 1.5)
        })
        // Selector / SetDefault: at most 144 x 40, and SetDefault must be as wide as Selector
        list.append(kit("Selector", 40, 40) { p in
            p.fill(Shapes.circle(20, 20, 17), p.s.buttonColor.cg(0.92))
            p.stroke(Shapes.path("M13 20 H27 M21 14 L27 20 L21 26"), dark.cg(), width: 3)
        })
        list.append(kit("SetDefault", 40, 40) { p in
            p.fill(Shapes.circle(20, 20, 17), p.s.buttonColor.cg(0.92))
            p.stroke(Shapes.path("M13 18 H27 M21 12 L27 18 L21 24"), dark.cg(), width: 3)
            p.stroke(Shapes.path("M12 29 H28"), p.s.accent.cg(), width: 3)
        })
        // Left / Right: exactly 40 x 40
        for (name, d) in [("Left", "M23 12 L15 20 L23 28"), ("Right", "M17 12 L25 20 L17 28")] {
            list.append(kit(name, 40, 40) { p in
                let c = Shapes.circle(20, 20, 17)
                p.fill(c, p.s.buttonColor.cg(0.16))
                p.stroke(c, p.s.buttonColor.cg(0.5), width: 1.2)
                p.stroke(Shapes.path(d), p.s.buttonColor.cg(), width: 3)
            })
        }
        // ShutDown / Restart: at most 128; BtnFocus: at most 144
        let action: (Painter, [String]) -> Void = { p, paths in
            let c = Shapes.circle(18, 18, 16)
            p.fill(c, p.s.buttonColor.cg(0.16))
            p.stroke(c, p.s.buttonColor.cg(0.5), width: 1.2)
            for d in paths { p.stroke(Shapes.path(d), p.s.buttonColor.cg(), width: 2.6) }
        }
        list.append(kit("ShutDown", 36, 36) { action($0, ["M12.5 12.5 A8 8 0 1 0 23.5 12.5", "M18 8.5 V17"]) })
        list.append(kit("Restart", 36, 36) { action($0, ["M25.5 15 A8 8 0 1 0 25 22", "M26 9.5 V15.5 H20"]) })
        // chris1111's BtnFocus: translucent dark disc inside a translucent light ring
        list.append(kit("BtnFocus", 50, 50) { p in
            p.fill(Shapes.circle(25, 25, 16.8), RGB(hex: "#4b4b4b").cg(0.514))
            p.stroke(Shapes.circle(25, 25, 18.4), RGB(hex: "#f2f2f2").cg(0.424), width: 3.2)
        })
        // Password box: at most 288 x 30; Dot: at most 10; Enter: at most 75 x 30; Lock: at most 144
        list.append(kit("Password", 200, 28) { p in
            let r = Shapes.rect(1, 1, 198, 26, 13)
            p.fill(r, p.s.buttonColor.cg(0.14))
            p.stroke(r, p.s.buttonColor.cg(0.5), width: 1)
        })
        list.append(kit("Dot", 7, 7) { p in p.fill(Shapes.circle(3.5, 3.5, 3.3), p.s.buttonColor.cg()) })
        list.append(kit("Enter", 28, 28) { p in
            p.fill(Shapes.circle(14, 14, 13), p.s.buttonColor.cg(0.92))
            p.stroke(Shapes.path("M8 14 H19 M15 9.5 L19.5 14 L15 18.5"), dark.cg(), width: 2.6)
        })
        list.append(kit("Lock", 80, 104) { p in
            p.stroke(Shapes.path("M22 46 V32 A18 18 0 0 1 58 32 V46"), p.s.buttonColor.cg(), width: 7)
            p.fill(Shapes.rect(10, 44, 60, 52, 12), p.s.buttonColor.cg(0.92))
            p.fill(Shapes.circle(40, 66, 6), dark.cg())
            p.stroke(Shapes.path("M40 70 V80"), dark.cg(), width: 5)
        })
        // Cursor: between 4 and 144; the tip is the top-left corner
        list.append(kit("Cursor", 24, 24) { p in
            let arrow = Shapes.path("M3 2 L3 19 L7.6 14.8 L10.6 21.6 L13.6 20.3 L10.7 13.6 L17 13.4 Z")
            p.fill(arrow, CGColor(gray: 1, alpha: 1))
            p.ctx.saveGState()
            p.ctx.addPath(arrow)
            p.ctx.setLineWidth(1.3)
            p.ctx.setLineJoin(.round)
            p.ctx.setStrokeColor(CGColor(gray: 0.07, alpha: 1))
            p.ctx.strokePath()
            p.ctx.restoreGState()
        })
        return list
    }

    // MARK: Background (optional, any size; OpenCanopy centres it and does not scale it)

    private static func background(_ s: ThemeSettings) -> IconSpec {
        let size = s.backgroundSize
        return IconSpec(name: "Background", group: .system, family: nil, isKit: true, isExternal: false,
                        design: size, pixels1x: size, pixels2x: size) { p in
            Renderer.drawBackground(p.ctx, canvas: size, export: size, p.s)
        }
    }
}
