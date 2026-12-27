import SwiftUI

/// What a screen does, drawn small: pale where a motion starts, solid where it ends.
struct MotionIcon: View {
    enum Motion {
        case scroll, message, card, alert, cell, zoom, pins
        case morph, drawer, sheet, search, typing, digits
    }

    let motion: Motion

    init(_ motion: Motion) { self.motion = motion }

    var body: some View {
        Canvas { context, _ in draw(in: &context) }
            .frame(width: 46, height: 46)
            .background(Color.graphite.opacity(0.055), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .accessibilityHidden(true)
    }

    private func draw(in context: inout GraphicsContext) {
        let (pale, soft, solid, red) = (Color.graphite.opacity(0.14), Color.graphite.opacity(0.34), Color.graphite, Color.vermilion)
        func box(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ radius: Double, _ color: Color) {
            let shape = Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius, style: .continuous)
            context.fill(shape, with: .color(color))
        }

        switch motion {
        case .scroll:
            box(10, 31, 17, 5, 2.5, pale)
            box(10, 21, 17, 5, 2.5, soft)
            box(10, 10, 26, 6, 3, solid)
            box(31, 21, 5, 15, 2.5, red)
        case .message:
            box(10, 24, 26, 5, 2.5, pale)
            box(10, 32, 18, 5, 2.5, pale)
            box(10, 9, 26, 10, 5, solid)
            box(13, 12, 4, 4, 2, red)
        case .card:
            box(10, 9, 9, 9, 3, pale)
            box(22, 11, 14, 5, 2.5, pale)
            box(9, 21, 28, 16, 5, solid)
            box(13, 25, 8, 8, 2.5, red)
        case .alert:
            box(7, 11, 32, 24, 8, pale)
            box(12, 15, 22, 16, 5, solid)
            box(18, 24, 10, 3, 1.5, red)
        case .cell:
            box(9, 9, 12, 12, 3, pale)
            box(25, 9, 12, 12, 3, pale)
            box(9, 25, 12, 12, 3, pale)
            box(18, 18, 20, 20, 5, solid)
            box(22, 32, 7, 2.5, 1.25, red)
        case .zoom:
            box(9, 26, 11, 11, 3, pale)
            box(12, 17, 17, 17, 4, soft)
            box(17, 9, 20, 24, 5, solid)
            box(21, 26, 8, 2.5, 1.25, red)
        case .pins:
            box(9, 9, 8, 13, 2.5, pale)
            box(9, 25, 8, 12, 2.5, pale)
            box(29, 9, 8, 9, 2.5, pale)
            box(29, 21, 8, 16, 2.5, pale)
            box(14, 12, 18, 22, 5, solid)
            box(20.5, 20.5, 5, 5, 2.5, red)
        case .morph:
            box(9, 31, 28, 6, 3, pale)
            box(13, 9, 20, 18, 5, solid)
            box(11, 33, 12, 2, 1, red)
        case .drawer:
            box(9, 13, 9, 3, 1.5, red)
            box(9, 20, 9, 3, 1.5, soft)
            box(9, 27, 9, 3, 1.5, pale)
            box(22, 9, 15, 28, 4.5, solid)
        case .sheet:
            box(9, 9, 28, 28, 6, pale)
            box(20, 12, 6, 6, 3, red)
            box(9, 22, 28, 15, 6, solid)
            box(20, 25, 6, 1.5, 0.75, .white.opacity(0.6))
        case .search:
            box(12, 9, 22, 28, 6, pale)
            box(8, 26, 30, 10, 5, solid)
            box(12, 29, 4, 4, 2, red)
        case .typing:
            box(8, 12, 30, 20, 8, solid)
            for (index, color) in [Color.white.opacity(0.35), .white.opacity(0.65), red].enumerated() {
                box(14 + Double(index) * 7, 20, 4, 4, 2, color)
            }
        case .digits:
            func digit(_ text: String, _ y: Double, _ color: Color) {
                context.draw(Text(text).font(.system(size: 21, weight: .heavy, design: .rounded)).foregroundColor(color), at: CGPoint(x: 21, y: y))
            }
            digit("7", 3, pale)
            digit("8", 23, solid)
            digit("9", 43, pale)
            box(32, 15, 3, 16, 1.5, red)
        }
    }
}
