import CoreGraphics
import CoreText
import Foundation
import ImageIO

/// Drawing helpers for one image. Coordinates are in the design space of the image
/// (1x pixels, y going down, like SVG); the context is already scaled for 1x or 2x.
final class Painter {
    let ctx: CGContext
    let s: ThemeSettings
    let scale: CGFloat
    let family: ColorFamily?
    /// Second colour of the last tile drawn (used to "punch" knobs in glyphs).
    private(set) var tileDark = RGB(hex: "#232838")

    static let dark = RGB(hex: "#1a2140")

    init(ctx: CGContext, s: ThemeSettings, scale: CGFloat, family: ColorFamily?) {
        self.ctx = ctx; self.s = s; self.scale = scale; self.family = family
    }

    // MARK: Colours

    func resolved(_ c1: String, _ c2: String) -> (RGB, RGB) {
        if s.singleColor { return (s.single.c1, s.single.c2) }
        if let f = family, let g = s.families[f], g.custom { return (g.c1, g.c2) }
        return (RGB(hex: c1), RGB(hex: c2))
    }

    static func gradient(_ stops: [(CGFloat, CGColor)]) -> CGGradient {
        let colors = stops.map { $0.1 } as CFArray
        let locations: [CGFloat] = stops.map { $0.0 }
        return CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: locations)!
    }

    // MARK: Primitive drawing

    func fill(_ path: CGPath, _ color: CGColor) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setFillColor(color)
        ctx.fillPath()
        ctx.restoreGState()
    }

    func stroke(_ path: CGPath, _ color: CGColor, width: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(color)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: Tile (128 x 128 boot entry icons)

    func tile(_ c1: String, _ c2: String) {
        let (a, b) = resolved(c1, c2)
        tileDark = b
        tileFrame(shadowFill: b.cg()) {
            self.ctx.drawLinearGradient(Painter.gradient([(0, a.cg()), (1, b.cg())]),
                                        start: CGPoint(x: 10, y: 7), end: CGPoint(x: 118, y: 115), options: [])
        }
    }

    /// The user's own image in the same tile shape (corner radius, shadow, gloss, border).
    func imageTile(_ img: CGImage) {
        let rect = CGRect(x: 10, y: 7, width: 108, height: 108)
        tileFrame(shadowFill: CGColor(gray: 0, alpha: 1)) {
            Renderer.drawUpright(self.ctx, img, in: Renderer.fill(img, in: rect))
        }
    }

    /// Shadow, clip to the tile shape, content, gloss and border.
    private func tileFrame(shadowFill: CGColor, _ content: () -> Void) {
        let r = CGFloat(min(max(s.cornerRadius, 0), 54))
        let path = Shapes.rect(10, 7, 108, 108, r)

        if s.shadow {
            ctx.saveGState()
            // Shadow offset and blur are in device space (y up, not scaled by the CTM).
            ctx.setShadow(offset: CGSize(width: 0, height: -3 * scale), blur: 6.4 * scale,
                          color: CGColor(gray: 0, alpha: 0.55))
            fill(path, shadowFill)
            ctx.restoreGState()
        }

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        content()
        if s.gloss > 0 {
            let g = CGFloat(s.gloss)
            ctx.addPath(Shapes.ellipse(40, 8, 80, 46))
            ctx.clip()
            ctx.drawLinearGradient(Painter.gradient([(0, CGColor(gray: 1, alpha: min(1, 0.38 * g))),
                                                     (0.5, CGColor(gray: 1, alpha: min(1, 0.06 * g))),
                                                     (1, CGColor(gray: 1, alpha: 0))]),
                                   start: CGPoint(x: 0, y: -38), end: CGPoint(x: 0, y: 54), options: [])
        }
        ctx.restoreGState()

        if s.border {
            stroke(Shapes.rect(10.5, 7.5, 107, 107, max(r - 0.5, 0)), CGColor(gray: 1, alpha: 0.28), width: 1)
        }
    }

    // MARK: Text

    private func font(_ size: CGFloat, _ weight: Int) -> CTFont {
        let w: CGFloat
        switch weight {
        case ..<450: w = 0
        case ..<550: w = 0.23
        case ..<650: w = 0.3
        default: w = 0.4
        }
        let traits: [String: Any] = [kCTFontWeightTrait as String: w]
        let attrs: [String: Any] = [kCTFontFamilyNameAttribute as String: s.fontFamily,
                                    kCTFontTraitsAttribute as String: traits]
        let desc = CTFontDescriptorCreateWithAttributes(attrs as CFDictionary)
        return CTFontCreateWithFontDescriptor(desc, size, nil)
    }

    private func line(_ str: String, _ size: CGFloat, _ weight: Int, _ color: CGColor, _ spacing: CGFloat) -> CTLine {
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font(size, weight),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
            NSAttributedString.Key(kCTKernAttributeName as String): spacing,
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: str, attributes: attrs) as CFAttributedString)
    }

    /// Draws text with its baseline at y. Text wider than maxWidth is shrunk to fit.
    func text(_ str: String, x: CGFloat, y: CGFloat, size: CGFloat, weight: Int = 600,
              alpha: CGFloat = 1, spacing: CGFloat = 0, centered: Bool = true,
              maxWidth: CGFloat = 100, color: RGB? = nil) {
        let c = (color ?? s.textColor).cg(alpha)
        var sz = size
        var sp = spacing
        var l = line(str, sz, weight, c, sp)
        var w = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
        if w > maxWidth && w > 0 {
            let k = maxWidth / w
            sz *= k; sp *= k
            l = line(str, sz, weight, c, sp)
            w = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
        }
        ctx.saveGState()
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)   // the context is flipped (y down)
        ctx.textPosition = CGPoint(x: centered ? x - w / 2 : x, y: y)
        CTLineDraw(l, ctx)
        ctx.restoreGState()
    }

    // MARK: Layouts

    /// "macOS / 15 / Sequoia" style tile.
    func versioned(_ caption: String, _ big: String, _ name: String, _ c1: String, _ c2: String) {
        tile(c1, c2)
        let n = big.count
        let bigSize: CGFloat = n <= 2 ? 52 : (n <= 4 ? 40 : 34)
        if s.showCaptions { text(caption, x: 64, y: 36, size: 13, weight: 600, alpha: 0.85, spacing: 2.5) }
        text(big, x: 64, y: n <= 2 ? 76 : 73, size: bigSize, weight: 700)
        if s.showNames && !name.isEmpty { text(name, x: 64, y: 100, size: 12.5, weight: 500, alpha: 0.9, spacing: 0.5) }
    }

    /// "LINUX / Ubuntu" style tile.
    func named(_ caption: String, _ name: String, _ c1: String, _ c2: String) {
        tile(c1, c2)
        let n = name.count
        let size: CGFloat = n <= 5 ? 30 : (n <= 7 ? 25 : (n <= 9 ? 20 : 17))
        if s.showCaptions { text(caption, x: 64, y: 40, size: 12, weight: 600, alpha: 0.8, spacing: 2.5) }
        text(name, x: 64, y: 72, size: size, weight: 700)
    }

    /// One stroke or fill of a glyph.
    struct Mark {
        var path: CGPath
        var width: CGFloat = 4.5
        var fill: RGB? = nil          // filled with this colour (then stroked)
        var fillTile = false          // filled with the tile's dark colour (then stroked)
        var alpha: CGFloat = 1
        var color: RGB? = nil         // stroke colour, default: text colour
        var noStroke = false
    }

    static func m(_ d: String, width: CGFloat = 4.5, alpha: CGFloat = 1) -> Mark {
        Mark(path: Shapes.path(d), width: width, alpha: alpha)
    }

    func marks(_ list: [Mark]) {
        for mk in list {
            if mk.fillTile { fill(mk.path, tileDark.cg()) }
            if let f = mk.fill { fill(mk.path, f.cg(mk.alpha)) }
            if !mk.noStroke { stroke(mk.path, (mk.color ?? s.textColor).cg(mk.alpha), width: mk.width) }
        }
    }

    /// Glyph tile with an optional label under the glyph.
    func glyph(_ c1: String, _ c2: String, _ list: [Mark], label: String?) {
        tile(c1, c2)
        if let label = label, s.showNames {
            ctx.saveGState()
            ctx.translateBy(x: 0, y: -7)
            marks(list)
            ctx.restoreGState()
            text(label, x: 64, y: 101, size: 13, weight: 600, alpha: 0.9, spacing: 1.5)
        } else {
            marks(list)
        }
    }

    // MARK: Badges

    enum Badge { case recovery, timeMachine, external }

    func badge(_ kind: Badge) {
        let cfg: (cx: CGFloat, cy: CGFloat, r: CGFloat, k: CGFloat, color: RGB, list: [Mark])
        switch kind {
        case .recovery:
            cfg = (104, 104, 17, 1, RGB(hex: "#ffb347"),
                   [Mark(path: Shapes.circle(0, 0, 9)), Mark(path: Shapes.circle(0, 0, 4)),
                    Painter.m("M-6.4 -6.4 L-2.8 -2.8 M6.4 -6.4 L2.8 -2.8 M-6.4 6.4 L-2.8 2.8 M6.4 6.4 L2.8 2.8")])
        case .timeMachine:
            cfg = (104, 104, 17, 1, RGB(hex: "#7ee3a0"),
                   [Painter.m("M-8.5 -3 A9 9 0 1 1 -6 6.5"), Painter.m("M-11 -8 L-8.5 -3 L-3.5 -5"),
                    Painter.m("M0 -5 V0 L4 3")])
        case .external:
            cfg = (108, 18, 15, 0.88, RGB(hex: "#ff8a3d"),
                   [Painter.m("M-7 3 V8 H7 V3"), Painter.m("M0 4 V-9"), Painter.m("M-5 -4 L0 -9 L5 -4")])
        }
        let (cx, cy, r, k, color, list) = cfg
        let disc = Shapes.circle(cx, cy, r)
        fill(disc, RGB(hex: "#0b1020").cg(0.92))
        stroke(disc, CGColor(gray: 1, alpha: 0.55), width: 1.5)
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.scaleBy(x: k, y: k)
        for mk in list { stroke(mk.path, color.cg(), width: 2.6) }
        ctx.restoreGState()
    }
}

// MARK: - Rendering

enum Renderer {

    /// Creates a bitmap of width x height pixels whose user space is `design` units, y down.
    static func draw(width: Int, height: Int, design: CGSize, _ body: (CGContext) -> Void) -> CGImage? {
        guard width > 0, height > 0,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        ctx.setShouldAntialias(true)
        ctx.setAllowsAntialiasing(true)
        ctx.interpolationQuality = .high
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: CGFloat(width) / design.width, y: -CGFloat(height) / design.height)
        body(ctx)
        return ctx.makeImage()
    }

    /// Draws an image the right way up in a flipped (y down) context.
    static func drawUpright(_ ctx: CGContext, _ img: CGImage, in rect: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: rect.minX, y: rect.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
        ctx.restoreGState()
    }

    /// Aspect-fit of an image in a rect.
    static func fit(_ img: CGImage, in rect: CGRect) -> CGRect {
        let iw = CGFloat(img.width), ih = CGFloat(img.height)
        guard iw > 0, ih > 0 else { return rect }
        let k = min(rect.width / iw, rect.height / ih)
        let w = iw * k, h = ih * k
        return CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
    }

    /// Aspect-fill of an image in a rect (the overflow is clipped by the caller).
    static func fill(_ img: CGImage, in rect: CGRect) -> CGRect {
        let iw = CGFloat(img.width), ih = CGFloat(img.height)
        guard iw > 0, ih > 0 else { return rect }
        let k = max(rect.width / iw, rect.height / ih)
        let w = iw * k, h = ih * k
        return CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
    }

    /// Renders one icon at the given pixel size.
    static func image(_ spec: IconSpec, _ s: ThemeSettings, pixels: CGSize) -> CGImage? {
        let scale = pixels.width / spec.design.width
        return draw(width: Int(pixels.width), height: Int(pixels.height), design: spec.design) { ctx in
            if let o = s.overrides[spec.name] {
                if s.shapeCustomIcons && !spec.isKit {
                    // Same shape as the generated tiles; external icons keep their badge.
                    let p = Painter(ctx: ctx, s: s, scale: scale, family: spec.family)
                    p.imageTile(o)
                    if spec.name.hasPrefix("Ext") { p.badge(.external) }
                } else {
                    drawUpright(ctx, o, in: fit(o, in: CGRect(origin: .zero, size: spec.design)))
                }
            } else {
                spec.draw(Painter(ctx: ctx, s: s, scale: scale, family: spec.family))
            }
        }
    }

    // MARK: Background

    /// The background is laid out around the centre of `canvas`. `export` is the size of the
    /// exported image, so the preview shows exactly what a screen of size `canvas` would show.
    static func drawBackground(_ ctx: CGContext, canvas: CGSize, export: CGSize, _ s: ThemeSettings) {
        ctx.setFillColor(s.bgBase.cg())
        ctx.fill(CGRect(origin: .zero, size: canvas))
        let c = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
        if let img = s.bgImage {
            let iw = CGFloat(img.width), ih = CGFloat(img.height)
            guard iw > 0, ih > 0 else { return }
            let k = max(export.width / iw, export.height / ih)   // aspect fill of the exported size
            let w = iw * k, h = ih * k
            drawUpright(ctx, img, in: CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h))
            return
        }
        let t = CGFloat(s.bgIntensity)
        blob(ctx, c, -2700, 500, 2000, 1000, s.bgAurora1, 0.22 * t)   // far sides (ultra-wide, 5K+)
        blob(ctx, c, 2700, -500, 2000, 1000, s.bgAurora2, 0.24 * t)
        blob(ctx, c, -540, -360, 1100, 540, s.bgAurora1, 0.42 * t)    // centre
        blob(ctx, c, 600, 380, 1100, 560, s.bgAurora2, 0.45 * t)
    }

    private static func blob(_ ctx: CGContext, _ c: CGPoint, _ dx: CGFloat, _ dy: CGFloat,
                             _ rx: CGFloat, _ ry: CGFloat, _ color: RGB, _ alpha: CGFloat) {
        let g = Painter.gradient([(0, color.cg(min(alpha, 1))), (1, color.cg(0))])
        ctx.saveGState()
        ctx.translateBy(x: c.x + dx, y: c.y + dy)
        ctx.scaleBy(x: rx, y: ry)
        ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1, options: [])
        ctx.restoreGState()
    }

    // MARK: Picker mock-up

    static let mockSize = CGSize(width: 1000, height: 340)

    /// Mock-up of the OpenCanopy picker, built from already rendered 2x icons.
    static func mock(_ s: ThemeSettings, icons: [String: CGImage]) -> CGImage? {
        let size = mockSize
        return draw(width: Int(size.width * 2), height: Int(size.height * 2), design: size) { ctx in
            if s.includeBackground {
                drawBackground(ctx, canvas: size, export: s.backgroundSize, s)
            } else {
                ctx.setFillColor(CGColor(gray: 0, alpha: 1))
                ctx.fill(CGRect(origin: .zero, size: size))
            }
            let p = Painter(ctx: ctx, s: s, scale: 2, family: nil)

            func put(_ name: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat? = nil, _ h: CGFloat? = nil) {
                guard let img = icons[name] ?? icons["HardDrive"] else { return }
                let iw = w ?? CGFloat(img.width) / 2, ih = h ?? CGFloat(img.height) / 2
                drawUpright(ctx, img, in: CGRect(x: x, y: y, width: iw, height: ih))
            }

            let entries = [("Apple15", "Macintosh HD"), ("AppleRecv", "Recovery"), ("Windows11", "Windows"),
                           ("Ubuntu", "Ubuntu"), ("ResetNVRAM", "Reset NVRAM")]
            let x0 = (size.width - CGFloat(entries.count) * 152) / 2
            let y0: CGFloat = 40
            put("Left", x0 - 60, y0 + 52)
            put("Right", x0 + CGFloat(entries.count) * 152 + 20, y0 + 52)
            put("Selected", x0, y0)
            for (i, e) in entries.enumerated() {
                let x = x0 + CGFloat(i) * 152
                let name = icons[e.0] != nil ? e.0 : (e.0.hasPrefix("Apple") ? "Apple" : "HardDrive")
                put(name, x + 8, y0 + 8)
                p.text(e.1, x: x + 72, y: y0 + 162, size: 12, weight: 400, alpha: 0.9, maxWidth: 140, color: RGB.white)
            }
            put("Selector", x0 + 52, y0 + 172)
            put("SetDefault", x0 + 204, y0 + 172)
            let bx = size.width / 2 - 40, by = y0 + 236
            put("BtnFocus", bx - 7, by - 7)
            put("ShutDown", bx, by)
            put("Restart", bx + 60, by)
            let px: CGFloat = 60, py = y0 + 230
            put("Lock", px, py - 10, 40, 52)
            put("Password", px + 54, py + 4)
            for k in 0..<6 { put("Dot", px + 65 + CGFloat(k) * 12, py + 14) }
            put("Enter", px + 260, py + 4)
            put("Cursor", size.width - 120, py + 10)
        }
    }

    // MARK: PNG and ICNS

    static func png(_ img: CGImage) -> Data? {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data as CFMutableData, "public.png" as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(dest, img, nil)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }

    /// ICNS with the two records OpenCanopy reads: ic07 (scale 1) and ic13 (scale 2).
    static func icns(png1x: Data, png2x: Data) -> Data {
        func u32(_ v: Int) -> Data {
            var b = UInt32(v).bigEndian
            return withUnsafeBytes(of: &b) { Data($0) }
        }
        var body = Data()
        body.append(Data("ic07".utf8)); body.append(u32(png1x.count + 8)); body.append(png1x)
        body.append(Data("ic13".utf8)); body.append(u32(png2x.count + 8)); body.append(png2x)
        var out = Data("icns".utf8)
        out.append(u32(body.count + 8))
        out.append(body)
        return out
    }
}
