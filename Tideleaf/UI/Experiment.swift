// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct RefractionLab: View {
    @Environment(\.words) var t
    @Environment(\.locale) var locale
    @Binding var incident: Double
    var out: Double { Experiment.waterAngle(incident) }
    private var angleLabel: String { "\(t("angle"))  \(Int(incident))°" }
    private var resultLabel: String {
        "\(t("refracted"))  \(out.formatted(.number.precision(.fractionLength(1)).locale(locale)))°"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Canvas { c, size in
                let w = size.width
                let h = size.height
                let middle = CGPoint(x: w / 2, y: h / 2)
                c.fill(Path(CGRect(x: 0, y: 0, width: w, height: h / 2)), with: .color(Color.secondary.opacity(0.09)))
                c.fill(Path(CGRect(x: 0, y: h / 2, width: w, height: h / 2)), with: .color(Color.blue.opacity(0.15)))
                var normal = Path()
                normal.move(to: CGPoint(x: w / 2, y: 0))
                normal.addLine(to: CGPoint(x: w / 2, y: h))
                c.stroke(normal, with: .color(Color.secondary), style: .init(lineWidth: 1, dash: [4, 4]))
                let r = min(h / 2 - 10, w / 2 - 15)
                func point(_ a: Double, _ radius: CGFloat) -> CGPoint {
                    CGPoint(
                        x: middle.x + sin(a * .pi / 180) * radius,
                        y: middle.y + cos(a * .pi / 180) * radius)
                }
                func ray(_ value: Double, side: CGFloat, color: Color) {
                    var ray = Path()
                    ray.move(to: middle)
                    ray.addLine(to: point(value, r * side))
                    c.stroke(ray, with: .color(color), style: .init(lineWidth: 3.5, lineCap: .round))
                    let sign: Double = side > 0 ? 90 : -90
                    var arc = Path()
                    arc.addArc(
                        center: middle, radius: 31, startAngle: .degrees(sign),
                        endAngle: .degrees(sign - value), clockwise: true)
                    c.stroke(arc, with: .color(color), lineWidth: 1.5)
                    let p = point(value, r * side)
                    c.fill(Path(ellipseIn: .init(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(color))
                }
                ray(incident, side: -1, color: .orange)
                ray(out, side: 1, color: .blue)
                c.fill(
                    Path(ellipseIn: CGRect(x: middle.x - 4, y: middle.y - 4, width: 8, height: 8)),
                    with: .color(Color.primary))
                c.draw(Text(t("normal")).font(.caption2), at: .init(x: w / 2 + 8, y: 12), anchor: .leading)
                c.draw(Text(t("air")).font(.caption.bold()), at: .init(x: w - 14, y: h / 2 - 18), anchor: .trailing)
                c.draw(Text(t("water")).font(.caption.bold()), at: .init(x: 14, y: h / 2 + 18), anchor: .leading)
            }.frame(height: 184).clipShape(RoundedRectangle(cornerRadius: 14)).accessibilityHidden(true)
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(angleLabel).fixedSize()
                    Spacer(minLength: 10)
                    Text(resultLabel).fixedSize()
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(angleLabel)
                    Text(resultLabel)
                }
            }.font(.footnote.bold()).monospacedDigit().accessibilityHidden(true)
            Slider(value: $incident, in: 0...80, step: 1)
                .accessibilityLabel(t("angle")).accessibilityValue("\(Int(incident))°, \(resultLabel)")
        }.padding(.vertical, 6).frame(maxWidth: .infinity)
    }
}

struct Connections: View {
    let lesson: Lesson
    let plan: Plan
    @EnvironmentObject var router: Router
    @Environment(\.words) var t

    var body: some View {
        let before = plan.lessons.filter { lesson.requires.contains($0.id) }
        let after = plan.lessons.filter { $0.requires.contains(lesson.id) }
        if !before.isEmpty || !after.isEmpty {
            Section(t("pathLink")) {
                ForEach(before + after) { node in
                    let previous = lesson.requires.contains(node.id)
                    let enabled = plan.available(node)
                    Button {
                        router.lesson = node.id
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(t(previous ? "prerequisite" : "unlocks")).font(.caption).foregroundStyle(
                                    .secondary)
                                Text(node.title).multilineTextAlignment(.leading)
                            }
                        } icon: {
                            Image(systemName: enabled ? (previous ? "arrow.up.left" : "arrow.down.right") : "lock")
                        }
                    }.disabled(!enabled)
                }
            }
        }
    }
}
