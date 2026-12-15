// SPDX-License-Identifier: AGPL-3.0-only
// Original AI Study Coach artwork. Coordinates in a square, with no baked-in system mask.
import SwiftUI

enum IconAppearance: String, CaseIterable {
    case standard = "StudyCoach"
    case dark = "StudyCoachDark"
    case tinted = "StudyCoachTinted"
}

struct StudyIcon: View {
    var variant: IconAppearance = .standard

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            let mono = variant == .tinted
            let dim = variant == .dark
            func color(_ rgb: Int, gray: Double) -> Color {
                if mono { return Color(white: gray) }
                return Color(
                    .sRGB, red: Double((rgb >> 16) & 255) / 255,
                    green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
            }
            let upper = color(dim ? 0x232848 : 0x37BCFF, gray: 0.23)
            let lower = color(dim ? 0x080A1D : 0x4821D6, gray: 0.035)
            let mid = color(dim ? 0x151833 : 0x175BFA, gray: 0.12)
            let field = Path(CGRect(x: 0, y: 0, width: 100, height: 100))
            context.fill(
                field,
                with: .linearGradient(
                    Gradient(colors: [upper, mid, lower]),
                    startPoint: CGPoint(x: 18, y: 0), endPoint: CGPoint(x: 80, y: 100)))
            context.fill(
                field,
                with: .radialGradient(
                    Gradient(colors: [Color.white.opacity(dim ? 0.08 : 0.18), .clear]),
                    center: CGPoint(x: 43, y: 13), startRadius: 0, endRadius: 47))

            // The fold of the open book is deliberately left visible at small sizes.
            func leftPage(back: Bool) -> Path {
                var p = Path()
                if back {
                    p.move(to: .init(x: 50, y: 83))
                    p.addCurve(to: .init(x: 13, y: 76), control1: .init(x: 40, y: 78), control2: .init(x: 29, y: 76))
                    p.addQuadCurve(to: .init(x: 10, y: 73), control: .init(x: 10, y: 76))
                    p.addLine(to: .init(x: 10, y: 40))
                    p.addQuadCurve(to: .init(x: 13, y: 37), control: .init(x: 10, y: 37))
                    p.addLine(to: .init(x: 50, y: 49))
                } else {
                    p.move(to: .init(x: 48.4, y: 77))
                    p.addCurve(to: .init(x: 19, y: 69), control1: .init(x: 39, y: 71), control2: .init(x: 28, y: 69))
                    p.addQuadCurve(to: .init(x: 16, y: 66), control: .init(x: 16, y: 69))
                    p.addLine(to: .init(x: 16, y: 32))
                    p.addQuadCurve(to: .init(x: 20, y: 29), control: .init(x: 16, y: 28.5))
                    p.addCurve(
                        to: .init(x: 48.4, y: 45), control1: .init(x: 31, y: 30.3), control2: .init(x: 41, y: 36))
                }
                p.closeSubpath()
                return p
            }
            let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 100, ty: 0)
            let back = leftPage(back: true)
            let page = leftPage(back: false)
            let cover = color(0x68C7FF, gray: 0.61)
            let fold = color(0x4485FE, gray: 0.38)
            let edge = color(dim ? 0x7BAAFF : 0xCDEBFF, gray: 0.80)
            let light = color(dim ? 0xC5EDFF : 0xFFFFFF, gray: 1.0)
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: Color.black.opacity(0.21), radius: 2.5, y: 3))
                for side in [back, back.applying(mirror)] {
                    layer.fill(
                        side,
                        with: .linearGradient(
                            Gradient(colors: [fold, cover]), startPoint: .init(x: 50, y: 38),
                            endPoint: .init(x: 50, y: 84)))
                }
            }
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: Color.black.opacity(0.19), radius: 1.8, y: 1.6))
                for (side, x) in [(page, 17.0), (page.applying(mirror), 83.0)] {
                    layer.fill(
                        side,
                        with: .linearGradient(
                            Gradient(colors: [light, light, edge]),
                            startPoint: .init(x: x, y: 36), endPoint: .init(x: 50, y: 46)))
                }
            }
            let ink = color(dim ? 0x174FDA : 0x2060EA, gray: 0.19)
            // A question on the left page, a check on the right.
            for i in 0..<2 {
                var line = Path()
                let y = 44.5 + CGFloat(i) * 9
                line.move(to: CGPoint(x: 24, y: y))
                line.addQuadCurve(
                    to: CGPoint(x: i == 0 ? 40 : 35, y: y + (i == 0 ? 5.5 : 3)),
                    control: CGPoint(x: 31, y: y + 1))
                context.stroke(line, with: .color(ink.opacity(0.74)), style: .init(lineWidth: 3.9, lineCap: .round))
            }
            var tick = Path()
            tick.move(to: CGPoint(x: 59, y: 55))
            tick.addLine(to: CGPoint(x: 64.5, y: 59.6))
            tick.addLine(to: CGPoint(x: 76, y: 44))
            context.stroke(tick, with: .color(ink), style: .init(lineWidth: 5.6, lineCap: .round, lineJoin: .round))

            var star = Path()
            star.move(to: .init(x: 50, y: 9))
            for i in 0..<4 {
                let theta = CGFloat(i) * .pi / 2
                func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                    CGPoint(x: 50 + x * cos(theta) - y * sin(theta), y: 24 + x * sin(theta) + y * cos(theta))
                }
                star.addCurve(to: point(15, 0), control1: point(2, -4), control2: point(4, -2))
            }
            star.closeSubpath()
            let gold = color(0xFFBF27, gray: 0.83)
            let lemon = color(0xFFFCBF, gray: 1)
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: gold.opacity(0.36), radius: 2.2))
                layer.fill(
                    star,
                    with: .linearGradient(
                        Gradient(colors: [lemon, gold]), startPoint: .init(x: 46, y: 10), endPoint: .init(x: 55, y: 38))
                )
                layer.stroke(star, with: .color(lemon), style: .init(lineWidth: 0.85, lineJoin: .round))
            }
        }.aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
    }
}

struct AppEmblem: View {
    @Environment(\.colorScheme) var scheme
    @ScaledMetric(relativeTo: .title) var length: CGFloat = 82
    var body: some View {
        StudyIcon(variant: scheme == .dark ? .dark : .standard)
            .frame(width: min(length, 112), height: min(length, 112))
            .clipShape(RoundedRectangle(cornerRadius: min(length, 112) * 0.225, style: .continuous))
    }
}
