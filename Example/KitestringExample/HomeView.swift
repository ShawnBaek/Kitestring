import Kitestring
import SwiftUI

struct HomeView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                KiteSky().frame(height: 330)
                List {
                    Section {
                        row("Listing", "A detail page, with a scroll view", "building.2.fill", .vermilion) { ListingDemo() }
                        row("Basket", "A list with steppers and a total", "basket.fill", .sea) { BasketDemo() }
                        row("Parcels", "UIKit, with a table view", "shippingbox.fill", .sun) { ParcelsDemo() }
                        row("Trip", "An alert of your own", "exclamationmark.bubble.fill", .ink) { TripDemo() }
                        row("Gallery", "UIKit, with a collection view", "square.grid.2x2.fill", .vermilion) { GalleryDemo() }
                    } header: {
                        Text("Your screen, a few lines more")
                    } footer: {
                        Text("Standard screens. Tap \(Image(systemName: "wind")) in each to see what is added, or to turn it off.")
                    }
                    Section("Text and small moments") {
                        row("Chat", "Someone is typing", "ellipsis", .ink) { ChatDemo() }
                        row("Split", "Digits roll, a receipt lands", "divide", .sun) { SplitDemo() }
                    }
                    Section("From one screen to another") {
                        row("Stays", "A card grows into its page", "house.fill", .vermilion) { StaysDemo() }
                        row("Pins", "Photos leave the grid and return", "photo.fill", .sea) { PinsDemo() }
                        row("Player", "A mini player opens into the full one", "play.fill", .vermilion) { PlayerDemo() }
                        row("Clubs", "A drawer, row by row", "sidebar.left", .ink) { DrawerDemo() }
                        row("Island", "A sheet makes room for the map", "map.fill", .sun) { MapDemo() }
                        row("Nearby", "A search bar grows into a page", "magnifyingglass", .sea) { NearbyDemo() }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color.cloud, ignoresSafeAreaEdges: .bottom)
            }
            .background(Color.sky.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.ink)
    }

    private func row<Destination: View>(
        _ title: String, _ detail: String, _ icon: String, _ color: Color,
        @ViewBuilder to destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink { destination() } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: icon).font(.system(size: 15, weight: .bold))
                    .foregroundStyle(color == .sun ? Color.ink : .white)
                    .frame(width: 38, height: 38)
                    .background(color, in: Diamond())
            }
        }
    }
}

/// Drag anywhere: the finger holds the string, the kite answers.
private struct KiteSky: View {
    @State private var tug = CGSize.zero

    var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let size = proxy.size
                let hand = CGPoint(x: size.width * 0.30 + tug.width, y: size.height - 8 + min(tug.height, 0))
                let kite = CGPoint(
                    x: size.width * 0.70 + tug.width * 0.55 + sin(time * 0.9) * 6,
                    y: size.height * 0.36 + tug.height * 0.45 + cos(time * 1.3) * 5
                )
                // The pull of the finger, from fully left to fully right, becomes the tilt.
                let tilt = pull(tug.width, from: -180, to: 180) * 70 - 20

                ZStack(alignment: .topLeading) {
                    Path { path in
                        path.move(to: hand)
                        path.addQuadCurve(to: kite, control: CGPoint(
                            x: (hand.x + kite.x) / 2 + 30,
                            y: (hand.y + kite.y) / 2 + 60 - min(abs(tug.width) + abs(tug.height), 60)
                        ))
                    }
                    .stroke(Color.ink, lineWidth: 1.5)

                    KiteShape(time: time)
                        .frame(width: 118, height: 210)
                        .rotationEffect(.degrees(tilt), anchor: UnitPoint(x: 0.5, y: 0.3))
                        .position(x: kite.x, y: kite.y + 42)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Kitestring").font(.display(34, .heavy))
                        Text("Pull the string.").font(.title3)
                    }
                    .foregroundStyle(Color.ink)
                    .padding(24)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        withAnimation(.interactiveSpring) { tug = value.translation }
                    }
                    .onEnded { _ in
                        Haptic.soft.play()
                        withAnimation(.kite(.swoop)) { tug = .zero }
                    }
            )
        }
    }
}

struct KiteShape: View {
    let time: Double

    var body: some View {
        Canvas { context, size in
            let sail = CGSize(width: size.width, height: size.height * 0.66)
            let (top, bottom) = (CGPoint(x: sail.width / 2, y: 0), CGPoint(x: sail.width / 2, y: sail.height))
            let (left, right) = (CGPoint(x: 0, y: sail.height * 0.38), CGPoint(x: sail.width, y: sail.height * 0.38))
            let middle = CGPoint(x: sail.width / 2, y: sail.height * 0.38)
            for (points, color) in [
                ([top, left, middle], Color.vermilion), ([top, right, middle], .sun),
                ([left, bottom, middle], .sun), ([right, bottom, middle], .vermilion),
            ] {
                context.fill(Path { $0.addLines(points); $0.closeSubpath() }, with: .color(color))
            }
            var tail = Path()
            tail.move(to: bottom)
            for step in 1...24 {
                let part = Double(step) / 24
                tail.addLine(to: CGPoint(
                    x: bottom.x + sin(part * 7 - time * 3) * 9 * part,
                    y: bottom.y + (size.height - sail.height) * part
                ))
            }
            context.stroke(tail, with: .color(.ink), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }
}

struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines([
                CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.midY),
                CGPoint(x: rect.midX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.midY),
            ])
            path.closeSubpath()
        }
    }
}

#Preview { HomeView() }
