import KitestringUI
import SwiftUI

/// A sheet over a map. What the map needs appears as the sheet makes room for it.
struct MapDemo: View {
    @State private var isRaised = true
    @State private var spent = 38.5
    @Environment(\.dismiss) private var dismiss

    private let top: CGFloat = 96
    private let peek: CGFloat = 84

    var body: some View {
        GeometryReader { proxy in
            let travel = proxy.size.height - peek - top
            KiteSheet(isRaised: $isRaised, top: top, peek: peek, haptics: true) {
                ZStack(alignment: .top) {
                    IslandMap().ignoresSafeArea()
                    // Rides on the edge of the sheet and fades on the way down.
                    place.kiteFollows(Kite(offsetY: travel), timing: KiteTiming(from: 0, to: 1))
                    mapTools.kiteFollows(.fade, timing: KiteTiming(from: 0, to: 0.45), reversed: true)
                }
            } sheet: {
                day
            }
        }
        .background(Color.sky.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard Rehearsal.name == "island" else { return }
            await Rehearsal.run([("lower", { isRaised = false }), ("raise", { isRaised = true })])
        }
    }

    private var place: some View {
        HStack(spacing: 14) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).frame(width: 44, height: 56)
            }
            .accessibilityLabel("Back")
            VStack(alignment: .leading, spacing: 2) {
                Text("Udo, Jeju").font(.headline)
                Text("Ferry back at 17:30").font(.footnote).foregroundStyle(Color.ink.opacity(0.65))
            }
            Spacer()
            Label("19°", systemImage: "wind").font(.headline)
        }
        .foregroundStyle(Color.ink)
        .padding(.trailing, 18)
        .frame(height: 68)
        .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 14)
        .padding(.top, 12)
    }

    private var mapTools: some View {
        VStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.ink)
                    .frame(width: 44, height: 44).background(.white, in: Circle())
            }
            .accessibilityLabel("Back")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 14)
            .padding(.top, 12)
            Spacer()
            HStack(spacing: 12) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Search the island")
                    Spacer()
                }
                .foregroundStyle(Color.ink.opacity(0.65))
                .padding(.horizontal, 18).frame(height: 52).background(.white, in: Capsule())
                Image(systemName: "location.fill").foregroundStyle(Color.sea)
                    .frame(width: 52, height: 52).background(.white, in: Circle())
            }
            .padding(.horizontal, 14)
            .padding(.bottom, peek + 16)
        }
    }

    private var day: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.ink.opacity(0.2)).frame(width: 38, height: 5).padding(.top, 10)
            HStack(alignment: .firstTextBaseline) {
                Text("Saturday").font(.display(24, .heavy))
                Spacer()
                Text("4 stops").foregroundStyle(Color.ink.opacity(0.65))
            }
            .padding(.horizontal, 24)
            .frame(height: 64)
            .contentShape(Rectangle())
            .onTapGesture { isRaised.toggle() }

            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 18) {
                    stop("09:10", "Ferry to Udo")
                    stop("10:00", "Black sand beach")
                    stop("12:30", "Peanut noodles")
                    stop("15:00", "Lighthouse walk")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
                .padding(.top, -8)
                VStack(spacing: 14) {
                    Text("Spent today").font(.headline).opacity(0.8)
                    RollingNumber(spent, format: .currency(code: "EUR").presentation(.narrow)).font(.display(46, .heavy))
                    Spacer(minLength: 0)
                    Button { spent += 4.5; Haptic.light.play() } label: {
                        Image(systemName: "plus").font(.system(size: 30, weight: .medium))
                            .frame(width: 92, height: 92).background(Color.ink.opacity(0.25), in: Circle())
                    }
                    .buttonStyle(SoftPress())
                    .accessibilityLabel("Add a coffee")
                    Text("Add a coffee").font(.subheadline).opacity(0.8)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white)
                .padding(.top, 28)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.sea.ignoresSafeArea(edges: .bottom))
            }
            .kiteFollows(.fade, timing: KiteTiming(from: 0.1, to: 0.8))
        }
        .foregroundStyle(Color.ink)
        .background(.white)
    }

    private func stop(_ time: String, _ name: String) -> some View {
        HStack(spacing: 16) {
            Text(time).font(.subheadline.monospacedDigit()).foregroundStyle(Color.ink.opacity(0.65))
            Text(name).font(.headline)
        }
    }
}

private struct IslandMap: View {
    var body: some View {
        Canvas { context, size in
            let (w, h) = (size.width, size.height)
            func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: w * x, y: h * y) }
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.sky))
            let coast = Path { path in
                path.move(to: point(0.30, 0.13))
                path.addCurve(to: point(0.90, 0.30), control1: point(0.55, 0.06), control2: point(0.86, 0.13))
                path.addCurve(to: point(0.72, 0.76), control1: point(0.96, 0.48), control2: point(0.90, 0.66))
                path.addCurve(to: point(0.14, 0.62), control1: point(0.50, 0.88), control2: point(0.18, 0.80))
                path.addCurve(to: point(0.30, 0.13), control1: point(0.08, 0.40), control2: point(0.08, 0.20))
            }
            context.stroke(coast, with: .color(.white.opacity(0.6)), lineWidth: 22)
            context.fill(coast, with: .color(Color(red: 0.97, green: 0.94, blue: 0.86)))
            var land = context
            land.clip(to: coast)
            let field = Color(red: 0.72, green: 0.84, blue: 0.62)
            for (x, y, fw, fh) in [(0.16, 0.18, 0.26, 0.12), (0.56, 0.22, 0.22, 0.16), (0.22, 0.46, 0.20, 0.14), (0.58, 0.54, 0.26, 0.14)] {
                land.fill(Path(roundedRect: CGRect(x: w * x, y: h * y, width: w * fw, height: h * fh), cornerRadius: 14), with: .color(field))
            }
            for road in [
                [point(0.10, 0.42), point(0.46, 0.38), point(0.95, 0.44)], [point(0.46, 0.08), point(0.48, 0.44), point(0.40, 0.85)],
                [point(0.48, 0.38), point(0.76, 0.18)], [point(0.46, 0.60), point(0.80, 0.74)],
            ] {
                let path = Path { $0.addLines(road) }
                land.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
            }
            let route = Path { $0.addLines([point(0.20, 0.41), point(0.46, 0.38), point(0.48, 0.44), point(0.46, 0.60), point(0.68, 0.692)]) }
            land.stroke(route, with: .color(.vermilion), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: [1, 9]))
            for (index, stop) in [point(0.20, 0.41), point(0.46, 0.38), point(0.46, 0.60), point(0.68, 0.692)].enumerated() {
                context.fill(Path(ellipseIn: CGRect(x: stop.x - 15, y: stop.y - 15, width: 30, height: 30)), with: .color(.vermilion))
                context.draw(Text("\(index + 1)").font(.system(size: 15, weight: .bold)).foregroundStyle(.white), at: stop)
            }
        }
        .accessibilityLabel("Map of the island with four stops")
    }
}
