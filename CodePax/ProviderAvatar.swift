import SwiftUI
import UIKit

/// A recognisable mark for each agent provider: Claude's orange starburst, Codex's terminal
/// prompt, and a generic mark for terminal-only CLIs. An image named `Provider-<agent>` in the
/// asset catalog replaces the drawn mark, so official artwork can be dropped in without code.
struct ProviderAvatar: View {
    let agent: String

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            Group {
                if let image = UIImage(named: "Provider-" + agent) {
                    Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
                } else {
                    drawn(side: side)
                }
            }.frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: side * 0.24, style: .continuous))
                .frame(width: geometry.size.width, height: geometry.size.height)
        }.accessibilityHidden(true)
    }

    @ViewBuilder
    private func drawn(side: CGFloat) -> some View {
        switch agent {
        case "claude":
            ZStack {
                Color(red: 0.96, green: 0.94, blue: 0.90)
                ClaudeBurst().fill(Color(red: 0.85, green: 0.47, blue: 0.34)).padding(side * 0.16)
            }
        case "codex":
            ZStack {
                Color(red: 0.07, green: 0.07, blue: 0.08)
                Text(verbatim: ">_").font(.system(size: side * 0.40, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white).offset(y: -side * 0.02)
            }
        case "gemini":
            ZStack {
                LinearGradient(colors: [Color(red: 0.26, green: 0.52, blue: 0.96), Color(red: 0.61, green: 0.42, blue: 0.93)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "sparkle").font(.system(size: side * 0.46, weight: .semibold)).foregroundStyle(.white)
            }
        default:
            ZStack {
                Color(.secondarySystemFill)
                Image(systemName: agent == "copilot" ? "person.crop.circle.badge.checkmark" : "terminal")
                    .font(.system(size: side * 0.40, weight: .medium)).foregroundStyle(.secondary)
            }
        }
    }
}

/// Claude's starburst: tapered rays of slightly uneven length around a common centre.
private struct ClaudeBurst: Shape {
    private static let lengths: [CGFloat] = [1, 0.86, 0.95, 0.8, 1, 0.9, 0.84, 0.97, 0.82, 0.93, 0.88, 0.99]

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let count = Self.lengths.count
        var path = Path()
        for (index, length) in Self.lengths.enumerated() {
            let angle = CGFloat(index) / CGFloat(count) * 2 * .pi - .pi / 2
            let tip = radius * length
            let halfWidth = radius * 0.085
            let base = radius * 0.12
            func point(_ distance: CGFloat, _ offset: CGFloat) -> CGPoint {
                CGPoint(x: center.x + cos(angle) * distance - sin(angle) * offset,
                        y: center.y + sin(angle) * distance + cos(angle) * offset)
            }
            var ray = Path()
            ray.move(to: point(base, -halfWidth * 0.6))
            ray.addLine(to: point(tip - halfWidth, -halfWidth))
            ray.addQuadCurve(to: point(tip - halfWidth, halfWidth), control: point(tip + halfWidth * 0.4, 0))
            ray.addLine(to: point(base, halfWidth * 0.6))
            ray.closeSubpath()
            path.addPath(ray)
        }
        path.addEllipse(in: CGRect(x: center.x - radius * 0.2, y: center.y - radius * 0.2, width: radius * 0.4, height: radius * 0.4))
        return path
    }
}
