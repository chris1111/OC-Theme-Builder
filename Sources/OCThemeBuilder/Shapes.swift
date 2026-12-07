import CoreGraphics
import Foundation

/// Small builder for the shapes used by the icons.
/// Path data uses the SVG syntax (absolute M L H V Q C A Z) in a y-down design space.
enum Shapes {

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r), transform: nil)
    }

    static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry), transform: nil)
    }

    static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat = 0) -> CGPath {
        let r = CGRect(x: x, y: y, width: w, height: h)
        let k = min(radius, w / 2, h / 2)
        if k <= 0 { return CGPath(rect: r, transform: nil) }
        return CGPath(roundedRect: r, cornerWidth: k, cornerHeight: k, transform: nil)
    }

    // MARK: SVG path data

    static func path(_ d: String) -> CGPath {
        let tokens = tokenize(d)
        let p = CGMutablePath()
        var i = 0
        var cmd: Character = "M"
        var cur = CGPoint.zero
        var start = CGPoint.zero

        func num() -> CGFloat {
            guard i < tokens.count, let v = Double(tokens[i]) else { i += 1; return 0 }
            i += 1
            return CGFloat(v)
        }

        while i < tokens.count {
            let t = tokens[i]
            if t.count == 1, let c = t.first, c.isLetter {
                cmd = c
                i += 1
                if cmd == "Z" || cmd == "z" {
                    p.closeSubpath()
                    cur = start
                }
                continue
            }
            switch cmd {
            case "M":
                let x = num(); let y = num()
                cur = CGPoint(x: x, y: y)
                p.move(to: cur)
                start = cur
                cmd = "L"                      // extra pairs after M are line-to
            case "L":
                let x = num(); let y = num()
                cur = CGPoint(x: x, y: y)
                p.addLine(to: cur)
            case "H":
                cur.x = num()
                p.addLine(to: cur)
            case "V":
                cur.y = num()
                p.addLine(to: cur)
            case "Q":
                let cx = num(); let cy = num(); let x = num(); let y = num()
                cur = CGPoint(x: x, y: y)
                p.addQuadCurve(to: cur, control: CGPoint(x: cx, y: cy))
            case "C":
                let x1 = num(); let y1 = num(); let x2 = num(); let y2 = num(); let x = num(); let y = num()
                cur = CGPoint(x: x, y: y)
                p.addCurve(to: cur, control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2))
            case "A":
                let rx = num(); let ry = num(); _ = num()
                let large = num() != 0; let sweep = num() != 0
                let x = num(); let y = num()
                let end = CGPoint(x: x, y: y)
                addArc(p, from: cur, to: end, radius: max(rx, ry), large: large, sweep: sweep)
                cur = end
            default:
                i += 1                          // unsupported command: skip its numbers
            }
        }
        return p
    }

    private static func tokenize(_ d: String) -> [String] {
        var out: [String] = []
        var numberBuf = ""
        func flush() { if !numberBuf.isEmpty { out.append(numberBuf); numberBuf = "" } }
        for ch in d {
            if ch.isLetter {
                flush(); out.append(String(ch))
            } else if ch == "-" {
                flush(); numberBuf = "-"
            } else if ch == "." {
                if numberBuf.contains(".") { flush() }
                numberBuf.append(ch)
            } else if ch.isNumber {
                numberBuf.append(ch)
            } else {
                flush()                         // space or comma
            }
        }
        flush()
        return out
    }

    /// SVG endpoint arc (circular, no rotation) converted to a centre arc.
    private static func addArc(_ p: CGMutablePath, from a: CGPoint, to b: CGPoint,
                               radius: CGFloat, large: Bool, sweep: Bool) {
        var r = abs(radius)
        if r == 0 || (a.x == b.x && a.y == b.y) { p.addLine(to: b); return }
        let x1p = (a.x - b.x) / 2
        let y1p = (a.y - b.y) / 2
        let lambda = (x1p * x1p + y1p * y1p) / (r * r)
        if lambda > 1 { r *= sqrt(lambda) }
        let r2 = r * r
        let num = r2 * r2 - r2 * y1p * y1p - r2 * x1p * x1p
        let den = r2 * y1p * y1p + r2 * x1p * x1p
        var coef = den == 0 ? 0 : sqrt(max(0, num / den))
        if large == sweep { coef = -coef }
        let cxp = coef * y1p
        let cyp = -coef * x1p
        let cx = cxp + (a.x + b.x) / 2
        let cy = cyp + (a.y + b.y) / 2
        let t1 = atan2((y1p - cyp) / r, (x1p - cxp) / r)
        let t2 = atan2((-y1p - cyp) / r, (-x1p - cxp) / r)
        var dt = t2 - t1
        if !sweep && dt > 0 { dt -= 2 * .pi }
        if sweep && dt < 0 { dt += 2 * .pi }
        // CG angles grow in the same numeric direction as SVG's positive sweep.
        p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: t1, endAngle: t1 + dt, clockwise: dt < 0)
    }
}
