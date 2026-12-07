import SwiftUI
import Combine

struct PreviewIcon: Identifiable {
    let id: String          // icon name
    let image: CGImage      // rendered at 2x
    let isKit: Bool
}

/// Re-renders the preview (on a background queue) shortly after the settings change.
final class PreviewModel: ObservableObject {
    @Published var entries: [PreviewIcon] = []
    @Published var kit: [PreviewIcon] = []
    @Published var mock: CGImage?

    private var cancellable: AnyCancellable?
    private var generation = 0
    private let queue = DispatchQueue(label: "OCThemeBuilder.preview", qos: .userInitiated)

    init(settings: SettingsModel) {
        cancellable = settings.$s
            .debounce(for: .milliseconds(150), scheduler: RunLoop.main)
            .sink { [weak self] s in self?.render(s) }
    }

    private func render(_ s: ThemeSettings) {
        generation += 1
        let gen = generation
        queue.async { [weak self] in
            var entries: [PreviewIcon] = []
            var kit: [PreviewIcon] = []
            var map: [String: CGImage] = [:]
            for spec in Catalog.all(s) where spec.name != "Background" {
                guard let img = Renderer.image(spec, s, pixels: spec.pixels2x) else { continue }
                map[spec.name] = img
                let icon = PreviewIcon(id: spec.name, image: img, isKit: spec.isKit)
                if spec.isKit { kit.append(icon) } else { entries.append(icon) }
            }
            let mock = Renderer.mock(s, icons: map)
            DispatchQueue.main.async {
                guard let self = self, gen == self.generation else { return }
                self.entries = entries
                self.kit = kit
                self.mock = mock
            }
        }
    }
}
