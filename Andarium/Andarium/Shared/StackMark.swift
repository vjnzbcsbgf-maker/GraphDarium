// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI

/// The app's mark drawn live, as the GraphDarium icon draws it
/// (`graphdarium/logo/make_logo.py`): a G traced on a hexagon with a graph node
/// at each end. A lit guest is white with a soft light behind it; an unlit
/// guest is dark grey, and a guest that stopped unexpectedly shows a red light.
struct StackMark: View {
    var lit: Bool
    var width: CGFloat = 150
    /// Red light for a guest that stopped unexpectedly.
    var fault = false

    var body: some View {
        // The light reaches past the mark, and a canvas clips to its frame, so
        // the canvas has a margin that takes no room in the layout.
        let margin = width * 0.5
        let height = width * MarkGeometry.bounds.height / MarkGeometry.bounds.width
        Canvas { context, size in
            let scale = (size.width - margin * 2) / MarkGeometry.bounds.width
            let place = CGAffineTransform(translationX: margin, y: margin)
                .scaledBy(x: scale, y: scale)
                .translatedBy(x: -MarkGeometry.bounds.minX, y: -MarkGeometry.bounds.minY)
            let area = MarkGeometry.bounds.applying(place)
            if lit || fault {
                let centre = CGPoint(x: area.midX, y: area.midY)
                let reach = area.width * 0.95
                let light = Path(ellipseIn: CGRect(x: centre.x - reach, y: centre.y - reach, width: reach * 2, height: reach * 2))
                let color: Color = fault ? .red : .white
                context.fill(light, with: .radialGradient(
                    Gradient(stops: [
                        .init(color: color.opacity(0.32), location: 0),
                        .init(color: color.opacity(0.11), location: 0.45),
                        .init(color: color.opacity(0), location: 1),
                    ]),
                    center: centre, startRadius: 0, endRadius: reach
                ))
            }
            // The room around each node is cut out of the trace, in a layer of
            // its own so that the light behind it stays whole.
            context.drawLayer { layer in
                layer.stroke(
                    MarkGeometry.trace.applying(place),
                    with: .linearGradient(
                        Gradient(colors: lit ? [Color(hex: 0xFFFFFF), Color(hex: 0xD2D8DE)] : [Color(hex: 0x6A7178), Color(hex: 0x454B51)]),
                        startPoint: CGPoint(x: area.midX, y: area.minY), endPoint: CGPoint(x: area.midX, y: area.maxY)),
                    style: StrokeStyle(lineWidth: MarkGeometry.width * scale, lineCap: .round, lineJoin: .round))
                layer.blendMode = .clear
                layer.fill(MarkGeometry.nodes(radius: MarkGeometry.node + MarkGeometry.gap).applying(place), with: .color(.black))
            }
            context.fill(
                MarkGeometry.nodes(radius: MarkGeometry.node).applying(place),
                with: .color(lit ? Color(hex: 0x8F9DAA) : Color(hex: 0x3A4550)))
        }
        .frame(width: width + margin * 2, height: height + margin * 2)
        .padding(-margin)
        .accessibilityHidden(true)
    }
}

/// The icon's geometry in its own pixels.
private enum MarkGeometry {
    static let centre = 512.0, radius = 272.0, width = 62.0, node = 58.0, gap = 26.0
    static let right = centre + radius * cos(.pi / 6)

    static let bounds = CGRect(
        x: centre - radius * cos(.pi / 6) - width / 2, y: centre - radius - width / 2,
        width: radius * cos(.pi / 6) * 2 + width / 2 + node, height: radius * 2 + width)

    private static func corner(_ degrees: Double) -> CGPoint {
        CGPoint(x: centre + radius * cos(degrees * .pi / 180), y: centre + radius * sin(degrees * .pi / 180))
    }

    static var trace: Path {
        Path { path in
            path.addLines([-30, -90, -150, 150, 90, 30].map(corner) + [CGPoint(x: right, y: centre), CGPoint(x: centre, y: centre)])
        }
    }

    static func nodes(radius: Double) -> Path {
        Path { path in
            for end in [corner(-30), CGPoint(x: centre, y: centre)] {
                path.addEllipse(in: CGRect(x: end.x - radius, y: end.y - radius, width: radius * 2, height: radius * 2))
            }
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
