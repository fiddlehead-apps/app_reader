import SwiftUI

/// Slim line drawing in the style of the app icon. Coordinates are those of the
/// 1024 px icon canvas (tools/make_icon.py); `area` is the part of it to show.
struct LineArt: View {
    let area: CGRect
    let width: CGFloat
    var lineWidth: CGFloat = 3.5
    var color: Color = .brand
    let draw: (inout Path) -> Void

    var body: some View {
        let scale = width / area.width
        Canvas { ctx, _ in
            var path = Path()
            draw(&path)
            let fit = CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: -area.minX, y: -area.minY)
            ctx.stroke(path.applying(fit), with: .color(color),
                       style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
        .frame(width: width, height: area.height * scale)
        .accessibilityHidden(true)
    }
}

extension Path {
    /// Fiddlehead curl starting at `start`, leaving in direction `heading`
    /// (degrees, 0 = up, clockwise). Same construction as `Pen.spiral` in tools/make_icon.py.
    mutating func addFiddlehead(at start: CGPoint, heading: Double, radius: Double, turns: Int = 3, left: Bool = false) {
        let h = heading * .pi / 180, flip: Double = left ? -1 : 1
        func place(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: start.x + flip * x * cos(h) - y * sin(h), y: start.y + flip * x * sin(h) + y * cos(h))
        }
        move(to: start)
        var from = 0.0
        for (i, f) in [1, 0.64, 0.33, 0.12].prefix(turns).enumerated() {
            let r = radius * f
            let (cx, a0) = i % 2 == 0 ? (from + r, Double.pi) : (from - r, 0)
            for k in 1...40 {
                let a = a0 + .pi * Double(k) / 40
                addLine(to: place(cx + r * cos(a), r * sin(a)))
            }
            from = cx - r * cos(a0)
        }
    }
}

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

/// An open book whose spine grows on as a fern stem and curls up. The motif of the app icon.
struct BookIllustration: View {
    var body: some View {
        LineArt(area: CGRect(x: 196, y: 236, width: 632, height: 560), width: 190) { p in
            let top: CGFloat = 268, bottom: CGFloat = 640, left: CGFloat = 214, right: CGFloat = 810, mid: CGFloat = 512
            // left and right page, top and bottom edges curving in towards the spine
            p.move(to: pt(mid, top + 34))
            p.addCurve(to: pt(left, top + 10), control1: pt(450, top - 6), control2: pt(320, top - 14))
            p.addLine(to: pt(left, bottom))
            p.addCurve(to: pt(mid, bottom + 24), control1: pt(320, bottom - 24), control2: pt(450, bottom - 16))
            p.move(to: pt(mid, top + 34))
            p.addCurve(to: pt(right, top + 10), control1: pt(574, top - 6), control2: pt(704, top - 14))
            p.addLine(to: pt(right, bottom))
            p.addCurve(to: pt(mid, bottom + 24), control1: pt(704, bottom - 24), control2: pt(574, bottom - 16))
            // the spine, which grows on below the book and curls into a fiddlehead
            p.move(to: pt(mid, top + 34))
            p.addLine(to: pt(mid, bottom + 90))
            p.addFiddlehead(at: pt(mid, bottom + 90), heading: 180, radius: 62)
            // running text on the left, lines indented like a folder tree on the right
            for (y, x1) in [(370, 452), (438, 452), (506, 400)] as [(CGFloat, CGFloat)] {
                p.move(to: pt(276, y))
                p.addLine(to: pt(x1, y))
            }
            for (y, x0, x1) in [(370, 572, 748), (438, 620, 748), (506, 620, 700)] as [(CGFloat, CGFloat, CGFloat)] {
                p.move(to: pt(x0, y))
                p.addLine(to: pt(x1, y))
            }
        }
    }
}
