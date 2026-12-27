import Kitestring
import SwiftUI

struct HomeView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PullTheString().frame(height: 272)
                List {
                    Section {
                        row("Listing", "The title follows the scroll", .scroll) { ListingDemo() }
                        row("Stays", "A card grows into its page", .zoom) { StaysDemo() }
                        row("Pins", "Photos leave the grid and return", .pins) { PinsDemo() }
                        row("Basket", "A message drops in", .message) { BasketDemo() }
                        row("Trip", "An alert of your own", .alert) { TripDemo() }
                        row("Parcels", "UITableView, and a card from below", .card) { ParcelsDemo() }
                        row("Gallery", "UICollectionView, and a page from a cell", .cell) { GalleryDemo() }
                    } header: {
                        Text("Kitestring, on your own screens")
                    } footer: {
                        Text("Tap \(Image(systemName: "wind")) where you see it for the lines that were added, or to turn them off.")
                    }
                    Section("KitestringUI, ready-made") {
                        row("Nearby", "A search bar grows into a page", .search) { NearbyDemo() }
                        row("Island", "A sheet makes room for the map", .sheet) { MapDemo() }
                        row("Places", "These sheets and a drawer in UIKit", .sheet) { PlacesDemo() }
                        row("Clubs", "A side menu, row by row", .drawer) { DrawerDemo() }
                        row("Player", "A mini player opens into the full one", .morph) { PlayerDemo() }
                        row("Chat", "Someone is typing", .typing) { ChatDemo() }
                        row("Split", "Digits roll to the new amount", .digits) { SplitDemo() }
                    }
                }
            }
            .background(Color.white.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.graphite)
    }

    private func row<Destination: View>(
        _ title: String, _ detail: String, _ motion: MotionIcon.Motion,
        @ViewBuilder to destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink { destination() } label: {
            HStack(spacing: 14) {
                MotionIcon(motion)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + 60 }
    }
}

/// The logo, to play with: the finger moves one number from 0 to 1, and a card becomes a kite.
private struct PullTheString: View {
    @State private var progress = 1.0
    @State private var start: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            (Text("Kite").fontWeight(.heavy) + Text("string").fontWeight(.light))
                .font(.system(size: 36)).tracking(-1)
                .padding(.top, 10)
            Text("Pull the dot.").font(.subheadline).foregroundStyle(.secondary).padding(.top, 2)
            GeometryReader { proxy in
                let width = proxy.size.width
                KiteFlightPath(progress: progress)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 2)
                            .onChanged { value in
                                let from = start ?? progress
                                start = from
                                progress = normalized(from + value.translation.width / width, from: 0, to: 1)
                            }
                            .onEnded { _ in
                                start = nil
                                Haptic.soft.play()
                                withAnimation(.swoop) { progress = 1 }
                            }
                    )
            }
        }
        .foregroundStyle(Color.graphite)
        .padding(.horizontal, 24)
        .padding(.bottom, 10)
        .accessibilityElement(children: .combine)
    }
}

private struct KiteFlightPath: View, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let ground = size.height - 34
            let (left, right) = (20.0, size.width - 46)
            func place(_ t: Double) -> CGPoint {
                CGPoint(x: left + (right - left) * t, y: ground - 44 - (ground - 98) * t * t)
            }
            for ghost in [0, 0.25, 0.5, 0.75] where ghost < progress - 0.08 {
                draw(ghost, at: place(ghost), color: .graphite.opacity(0.06 + ghost * 0.28), in: context)
            }

            // The scale of the logo. The dot is where the finger is.
            for step in 0...20 {
                let x = left + (right - left) * Double(step) / 20
                let height = step % 5 == 0 ? 9.0 : 4.0
                context.fill(Path(CGRect(x: x, y: ground + 9, width: 1, height: height)), with: .color(.graphite.opacity(0.28)))
            }
            let dot = CGPoint(x: left + (right - left) * progress, y: ground)
            let kite = place(progress)
            draw(progress, at: kite, color: .graphite, in: context)
            var string = Path()
            string.move(to: CGPoint(x: left, y: ground))
            string.addQuadCurve(to: kite, control: CGPoint(x: left + (kite.x - left) * 0.72, y: ground + 2))
            context.stroke(string, with: .color(.vermilion), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            for (radius, color) in [(3.5, Color.vermilion), (13, .vermilion.opacity(0.16)), (6.5, .vermilion)] {
                let center = radius == 3.5 ? kite : dot
                context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)), with: .color(color))
            }
            context.draw(
                Text(min(max(progress, 0), 1), format: .number.precision(.fractionLength(2)))
                    .font(.footnote.weight(.semibold)).monospacedDigit().foregroundColor(.graphite),
                at: CGPoint(x: dot.x, y: ground + 28)
            )
        }
    }

    /// A card at 0, a kite at 1.
    private func draw(_ t: Double, at center: CGPoint, color: Color, in context: GraphicsContext) {
        func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * t }
        let points = [
            CGPoint(x: mix(-13, 0), y: mix(-18, -36)), CGPoint(x: mix(13, 30), y: mix(-18, -10)),
            CGPoint(x: mix(13, 0), y: mix(18, 50)), CGPoint(x: mix(-13, -30), y: mix(18, -10)),
        ].map { $0.applying(CGAffineTransform(rotationAngle: t * 0.38)) }
            .map { CGPoint(x: center.x + $0.x, y: center.y + $0.y) }
        var sail = Path()
        sail.addLines(points)
        sail.closeSubpath()
        context.fill(sail, with: .color(color))
        guard color == .graphite else { return }
        context.stroke(sail, with: .color(color), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
        var folds = Path()
        for point in points {
            folds.move(to: center)
            folds.addLine(to: point)
        }
        context.stroke(folds, with: .color(.white.opacity(0.35 * min(max(t, 0), 1))), lineWidth: 1)
    }
}

#Preview { HomeView() }
