import CoreGraphics
import Foundation

struct ExportResult: Identifiable {
    let id = UUID()
    let folder: URL
    let count: Int
    let config: String
}

struct ExportError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum Exporter {

    /// Size rules checked by OpenCanopy (GuiApp.c / Images.c) for the 1x image.
    /// exact: width and height must match; otherwise both must be <= max (OpenCanopy compares
    /// both sides with the maximum width). Background has no rule.
    private static let rules: [String: (w: Int, h: Int, exact: Bool)] = [
        "Cursor": (144, 144, false), "Selected": (144, 144, true),
        "Selector": (144, 40, false), "SetDefault": (144, 40, false),
        "Left": (40, 40, true), "Right": (40, 40, true),
        "ShutDown": (128, 128, false), "Restart": (128, 128, false), "BtnFocus": (144, 144, false),
        "Password": (288, 30, false), "Lock": (144, 144, false), "Enter": (75, 30, false), "Dot": (10, 10, false),
    ]

    static let required = ["Cursor", "Selected", "Selector", "SetDefault", "Left", "Right", "ShutDown", "Restart",
                           "BtnFocus", "Password", "Dot", "Enter", "Lock", "HardDrive", "ExtHardDrive"]

    static func validate(_ spec: IconSpec) -> String? {
        if spec.name == "Background" { return nil }
        let w = Int(spec.pixels1x.width), h = Int(spec.pixels1x.height)
        if Int(spec.pixels2x.width) != 2 * w || Int(spec.pixels2x.height) != 2 * h {
            return String(format: NSLocalizedString("%@: the 2x image must be twice the 1x image", comment: ""), spec.name)
        }
        let rule = rules[spec.name] ?? (128, 128, true)          // boot entry icons
        let ok = rule.exact ? (w == rule.w && h == rule.h) : (w >= 1 && h >= 1 && w <= rule.w && h <= rule.w)
        return ok ? nil : String(format: NSLocalizedString("%@: %ld × %ld does not fit the OpenCanopy size rule", comment: ""), spec.name, w, h)
    }

    static func checkNames(_ s: ThemeSettings) throws {
        for (label, v) in [(NSLocalizedString("Pack", comment: ""), s.packName), (NSLocalizedString("Theme", comment: ""), s.themeName)] {
            let t = v.trimmingCharacters(in: .whitespaces)
            if t.isEmpty { throw ExportError(message: String(format: NSLocalizedString("%@ name is empty.", comment: ""), label)) }
            if t.contains("/") || t.contains("\\") || t.contains(":") {
                throw ExportError(message: String(format: NSLocalizedString("%@ name cannot contain / \\ or :", comment: ""), label))
            }
        }
    }

    static func configText(_ s: ThemeSettings) -> String {
        """
        config.plist → Misc → Boot
          PickerMode        External
          PickerVariant     \(s.packName)\\\(s.themeName)
          PickerAttributes  must include 0x0080 (OC_ATTR_USE_FLAVOUR_ICON),
                            for example 145 (0x91 = volume icon + pointer control + flavour icons)

        config.plist → UEFI → Drivers
          OpenCanopy.efi must be loaded.

        Keep Resources/Font and Resources/Label from OcBinaryData.
        Windows versions and Linux distributions need a .contentFlavour file
        on the volume, for example: Windows11:Windows  or  Ubuntu:Linux
        """
    }

    /// Writes <base>/<Pack>/<Theme>/*.icns. Runs on a background thread.
    static func export(_ s: ThemeSettings, to base: URL, progress: @escaping (Double) -> Void) throws -> ExportResult {
        try checkNames(s)
        let pack = s.packName.trimmingCharacters(in: .whitespaces)
        let theme = s.themeName.trimmingCharacters(in: .whitespaces)
        let folder = base.appendingPathComponent(pack, isDirectory: true).appendingPathComponent(theme, isDirectory: true)

        let specs = Catalog.all(s)
        let names = Set(specs.map { $0.name })
        for r in required where !names.contains(r) {
            throw ExportError(message: String(format: NSLocalizedString("Missing required icon %@.", comment: ""), r))
        }
        for spec in specs {
            if let problem = validate(spec) { throw ExportError(message: problem) }
        }

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (i, spec) in specs.enumerated() {
            guard let img1 = Renderer.image(spec, s, pixels: spec.pixels1x), let png1 = Renderer.png(img1) else {
                throw ExportError(message: String(format: NSLocalizedString("Could not render %@.", comment: ""), spec.name))
            }
            var png2 = png1
            if spec.pixels2x != spec.pixels1x {
                guard let img2 = Renderer.image(spec, s, pixels: spec.pixels2x), let p = Renderer.png(img2) else {
                    throw ExportError(message: String(format: NSLocalizedString("Could not render %@.", comment: ""), spec.name + " (2x)"))
                }
                png2 = p
            }
            let data = Renderer.icns(png1x: png1, png2x: png2)
            try data.write(to: folder.appendingPathComponent(spec.name + ".icns"), options: .atomic)
            progress(Double(i + 1) / Double(specs.count))
        }
        return ExportResult(folder: folder, count: specs.count, config: configText(s))
    }
}
