import AppKit
import ImageIO
import UniformTypeIdentifiers

// MARK: - Images chosen or dropped by the user

enum ImageLoader {

    /// Loads the largest image of a file (PNG, JPEG, TIFF, HEIC, ICNS...).
    static func cgImage(at url: URL) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        var best: CGImage? = nil
        for i in 0..<CGImageSourceGetCount(src) {
            if let img = CGImageSourceCreateImageAtIndex(src, i, nil), img.width > (best?.width ?? 0) {
                best = img
            }
        }
        return best
    }

    /// Open panel (main thread).
    static func choose() -> CGImage? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return ImageLoader.cgImage(at: url)
    }

    /// Handles a drop of image files. `done` runs on the main thread.
    static func load(_ providers: [NSItemProvider], _ done: @escaping (CGImage) -> Void) -> Bool {
        let type = UTType.fileURL.identifier
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(type) }) else { return false }
        provider.loadItem(forTypeIdentifier: type, options: nil) { item, _ in
            var url: URL? = nil
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let u = item as? URL {
                url = u
            }
            guard let u = url, let img = ImageLoader.cgImage(at: u) else { return }
            DispatchQueue.main.async { done(img) }
        }
        return true
    }
}
