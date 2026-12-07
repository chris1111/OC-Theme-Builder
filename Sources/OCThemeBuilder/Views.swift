import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ErrorItem: Identifiable {
    let id = UUID()
    let text: String
}

// MARK: - Main window

struct ContentView: View {
    @EnvironmentObject var m: SettingsModel
    @EnvironmentObject var preview: PreviewModel
    @State private var exporting = false
    @State private var progress = 0.0
    @State private var result: ExportResult?
    @State private var error: ErrorItem?

    var body: some View {
        HSplitView {
            SettingsPane()
                .frame(minWidth: 340, idealWidth: 380, maxWidth: 480)
            PreviewPane()
                .frame(minWidth: 620, maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 1060, minHeight: 720)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: export) {
                    Text(verbatim: "Build")
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                }
                .keyboardShortcut("b", modifiers: .command)
                .help(Text(verbatim: "Build (⌘B)"))
                .disabled(exporting)
            }
        }
        .overlay(exportOverlay)
        .sheet(item: $result) { r in ExportResultView(result: r) }
        .alert(item: $error) { e in
            Alert(title: Text("Export failed"), message: Text(verbatim: e.text), dismissButton: .default(Text("OK")))
        }
    }

    @ViewBuilder private var exportOverlay: some View {
        if exporting {
            ZStack {
                Color.black.opacity(0.45)
                VStack(spacing: 12) {
                    Text("Exporting…").font(.headline)
                    ProgressView(value: progress).frame(width: 260)
                }
                .padding(24)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.16)))
            }
        }
    }

    private func export() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = NSLocalizedString("Export here", comment: "")
        panel.message = NSLocalizedString("Choose where to save the theme.", comment: "")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let s = m.s
        progress = 0
        exporting = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let r = try Exporter.export(s, to: url) { p in
                    DispatchQueue.main.async { progress = p }
                }
                DispatchQueue.main.async { exporting = false; result = r }
            } catch {
                let text = error.localizedDescription
                DispatchQueue.main.async { exporting = false; self.error = ErrorItem(text: text) }
            }
        }
    }
}

// MARK: - Settings

struct SettingsPane: View {
    @EnvironmentObject var m: SettingsModel
    @State private var bgTargeted = false

    private static let pixelFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.allowsFloats = false
        f.minimum = 320
        f.maximum = NSNumber(value: ThemeSettings.maxBackgroundSide)
        return f
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                themeBox
                styleBox
                colorsBox
                textBox
                kitBox
                flavoursBox
                backgroundBox
                customBox
            }
            .padding(14)
        }
    }

    // MARK: Helpers

    private func box<Content: View>(_ title: LocalizedStringKey, @ViewBuilder _ content: () -> Content) -> some View {
        GroupBox(label: Text(title).font(.headline)) {
            VStack(alignment: .leading, spacing: 8) { content() }
                .padding(6)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func slider(_ title: LocalizedStringKey, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                        format: String = "%.0f") -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(verbatim: String(format: format, value.wrappedValue))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            Slider(value: value, in: range)
        }
    }

    private func note(_ key: LocalizedStringKey) -> some View {
        Text(key).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private func gradientRow(_ from: Binding<Color>, _ to: Binding<Color>) -> some View {
        HStack(spacing: 16) {
            ColorPicker("From", selection: from, supportsOpacity: false)
            ColorPicker("To", selection: to, supportsOpacity: false)
        }
    }

    // MARK: Boxes

    private var themeBox: some View {
        box("Theme") {
            HStack {
                Text("Pack").frame(width: 80, alignment: .leading)
                TextField("", text: $m.s.packName)
            }
            HStack {
                Text("Name").frame(width: 80, alignment: .leading)
                TextField("", text: $m.s.themeName)
            }
            Text(verbatim: "PickerVariant: \(m.s.packName)\\\(m.s.themeName)")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
        }
    }

    private var styleBox: some View {
        box("Style") {
            slider("Corner radius", $m.s.cornerRadius, 0...54)
            slider("Gloss", $m.s.gloss, 0...1.5, format: "%.2f")
            Toggle("Shadow", isOn: $m.s.shadow)
            Toggle("Border", isOn: $m.s.border)
        }
    }

    private var colorsBox: some View {
        box("Colours") {
            Toggle("One gradient for every icon", isOn: $m.s.singleColor)
            if m.s.singleColor {
                gradientRow(m.color(\.single.c1), m.color(\.single.c2))
            } else {
                ForEach(ColorFamily.allCases) { f in
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle(isOn: m.familyCustom(f)) { Text(verbatim: f.title) }
                        if m.s.families[f]?.custom ?? false {
                            gradientRow(m.familyColor(f, second: false), m.familyColor(f, second: true))
                                .padding(.leading, 20)
                        }
                    }
                }
                note("Unchecked families keep the colours of each icon.")
            }
        }
    }

    private var textBox: some View {
        box("Text") {
            Picker("Font", selection: $m.s.fontFamily) {
                ForEach(SettingsModel.fontFamilies, id: \.self) { name in
                    Text(verbatim: name).tag(name)
                }
            }
            Toggle("Small captions (macOS, LINUX…)", isOn: $m.s.showCaptions)
            Toggle("Names and labels", isOn: $m.s.showNames)
            ColorPicker("Text and glyph colour", selection: m.color(\.textColor), supportsOpacity: false)
        }
    }

    private var kitBox: some View {
        box("Picker kit") {
            ColorPicker("Accent colour", selection: m.color(\.accent), supportsOpacity: false)
            ColorPicker("Buttons colour", selection: m.color(\.buttonColor), supportsOpacity: false)
            slider("Selection highlight", $m.s.selectionOpacity, 0.05...0.4, format: "%.2f")
        }
    }

    private var flavoursBox: some View {
        box("Flavours") {
            ForEach(IconGroup.optional) { g in
                Toggle(isOn: m.includes(g)) { Text(verbatim: g.title) }
            }
            Toggle("External drive variants (Ext…)", isOn: $m.s.includeExternal)
            note("The picker kit, HardDrive, ExtHardDrive, Apple, AppleRecv and AppleTM are always exported.")
        }
    }

    private var backgroundBox: some View {
        box("Background") {
            Toggle("Include a background", isOn: $m.s.includeBackground)
            if m.s.includeBackground {
                Group {
                    Picker("Size", selection: $m.s.bgMode) {
                        Text("Preset").tag(BackgroundSizeMode.preset)
                        Text("This screen").tag(BackgroundSizeMode.screen)
                        Text("Custom").tag(BackgroundSizeMode.custom)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    sizeDetail
                    sizeSummary
                    note("OpenCanopy centres the background and does not scale it: a larger image covers more screens.")
                }
                Group {
                    Divider()
                    ColorPicker("Base colour", selection: m.color(\.bgBase), supportsOpacity: false)
                    ColorPicker("Aurora colour 1", selection: m.color(\.bgAurora1), supportsOpacity: false)
                    ColorPicker("Aurora colour 2", selection: m.color(\.bgAurora2), supportsOpacity: false)
                    slider("Aurora intensity", $m.s.bgIntensity, 0...2, format: "%.2f")
                    HStack {
                        Button("Choose image…") {
                            if let img = ImageLoader.choose() { m.s.bgImage = img }
                        }
                        if m.s.bgImage != nil {
                            Button("Remove image") { m.s.bgImage = nil }
                        }
                    }
                    note("You can also drop an image on this box. It fills the exported size and replaces the aurora.")
                }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(bgTargeted ? Color.accentColor : Color.clear, lineWidth: 2))
        .onDrop(of: [UTType.fileURL], isTargeted: $bgTargeted) { providers in
            ImageLoader.load(providers) { img in m.s.bgImage = img }
        }
    }

    @ViewBuilder private var sizeSummary: some View {
        let size = m.s.backgroundSize
        Text(verbatim: String(format: NSLocalizedString("Exported size: %ld × %ld (same image for 1x and 2x)", comment: ""),
                              Int(size.width), Int(size.height)))
            .font(.caption)
            .foregroundColor(.secondary)
        if size.width * size.height > 7680 * 4320 {
            note("Very large image: OpenCanopy may take longer to show the picker.")
        }
    }

    @ViewBuilder private var sizeDetail: some View {
        switch m.s.bgMode {
        case .preset:
            Picker("Preset", selection: $m.s.bgPreset) {
                ForEach(BackgroundPreset.all) { p in
                    Text(verbatim: "\(p.w) × \(p.h) — " + NSLocalizedString(p.note, comment: "")).tag(p)
                }
            }
            .labelsHidden()
        case .screen:
            HStack {
                Text(verbatim: String(format: NSLocalizedString("Main screen: %ld × %ld pixels", comment: ""),
                                      Int(m.s.bgScreen.width), Int(m.s.bgScreen.height)))
                Spacer()
                Button("Refresh") { m.s.bgScreen = SettingsModel.screenPixels }
            }
        case .custom:
            HStack {
                Text("Width")
                TextField("", value: $m.s.bgCustomWidth, formatter: SettingsPane.pixelFormatter)
                    .frame(width: 70)
                Text("Height")
                TextField("", value: $m.s.bgCustomHeight, formatter: SettingsPane.pixelFormatter)
                    .frame(width: 70)
            }
        }
    }

    private var customBox: some View {
        box("Custom icons") {
            Text(verbatim: String(format: NSLocalizedString("Replaced icons: %ld", comment: ""), m.s.overrides.count))
            Toggle("Give replaced icons the same shape as the other icons", isOn: $m.s.shapeCustomIcons)
            note("Drop a PNG on an icon in the preview to replace it. Right-click an icon to reset it.")
            HStack {
                Button("Reset all custom icons") { m.s.overrides = [:] }
                    .disabled(m.s.overrides.isEmpty)
                Spacer()
                Button("Reset all settings") { m.resetToDefaults() }
            }
        }
    }
}

// MARK: - Preview

struct PreviewPane: View {
    @EnvironmentObject var m: SettingsModel
    @EnvironmentObject var preview: PreviewModel
    private let columns = [GridItem(.adaptive(minimum: 140, maximum: 170), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let mock = preview.mock {
                    Image(decorative: mock, scale: 2)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 1000)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.15), lineWidth: 1))
                }
                Text("Boot entry icons").font(.headline).foregroundColor(.white)
                Text("Drop a PNG on an icon to replace it. Right-click for more options.")
                    .font(.caption).foregroundColor(Color.white.opacity(0.7))
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(preview.entries) { IconCell(icon: $0) }
                }
                Text("Picker kit").font(.headline).foregroundColor(.white)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(preview.kit) { IconCell(icon: $0) }
                }
            }
            .padding(18)
        }
        .background(m.s.bgBase.color)
    }
}

struct IconCell: View {
    @EnvironmentObject var m: SettingsModel
    let icon: PreviewIcon
    @State private var targeted = false

    var body: some View {
        VStack(spacing: 4) {
            Image(decorative: icon.image, scale: 2)
                .frame(minWidth: 128, minHeight: 128)
            Text(verbatim: icon.id)
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.85))
                .lineLimit(1)
            if m.s.overrides[icon.id] != nil {
                Text("Custom").font(.system(size: 9, weight: .semibold)).foregroundColor(.orange)
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 10).stroke(targeted ? Color.accentColor : Color.clear, lineWidth: 2))
        .onDrop(of: [UTType.fileURL], isTargeted: $targeted) { providers in
            ImageLoader.load(providers) { img in m.s.overrides[icon.id] = img }
        }
        .contextMenu {
            Button("Replace with an image…") {
                if let img = ImageLoader.choose() { m.s.overrides[icon.id] = img }
            }
            Button("Reset to generated icon") { m.s.overrides[icon.id] = nil }
        }
        .help(Text(verbatim: icon.id))
    }
}

// MARK: - Export result

struct ExportResultView: View {
    let result: ExportResult
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Theme exported").font(.title2)
            Text(verbatim: String(format: NSLocalizedString("%ld files written to:", comment: ""), result.count))
            Text(verbatim: result.folder.path)
                .font(.system(size: 12, design: .monospaced))
            Text("Settings for config.plist").font(.headline)
            ScrollView {
                Text(verbatim: result.config)
                    .font(.system(size: 12, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 210)
            .padding(8)
            .background(Color.black.opacity(0.25))
            .cornerRadius(6)
            HStack {
                Button("Copy settings") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(result.config, forType: .string)
                }
                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([result.folder])
                }
                Spacer()
                Button("Done") { presentationMode.wrappedValue.dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 580)
    }
}
