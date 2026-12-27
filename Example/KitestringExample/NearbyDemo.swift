import Kitestring
import SwiftUI

/// A search bar floats over the map, grows into a card, and fills the screen when you search.
struct NearbyDemo: View {
    private static let stops: [KiteStop] = [.height(76), .fraction(0.45), .full]
    @State private var stop = stops[1]
    @State private var isSearching = false
    @State private var words = ""
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        KiteFloatingSheet(stop: $stop, stops: Self.stops, haptics: true) {
            // The middle of the map stays in the middle of what is visible.
            ParkMap()
                .padding(.vertical, -140)
                .kiteFollows(Kite(offsetY: 120, opacity: 1), timing: KiteTiming(from: 0, to: 0.5))
                .background(Color.sky)
                .overlay(alignment: .topLeading) {
                    BackButton().padding(.leading, 20).padding(.top, 66)
                        .kiteFollows(.fade, timing: KiteTiming(from: 0.55, to: 0.8), reversed: true)
                }
        } accessory: {
            mapButtons
        } sheet: {
            VStack(spacing: 0) {
                searchBar
                ZStack(alignment: .top) {
                    places.opacity(isSearching ? 0 : 1).animation(swap(after: isSearching), value: isSearching).allowsHitTesting(!isSearching).accessibilityHidden(isSearching)
                    results.opacity(isSearching ? 1 : 0).animation(swap(after: !isSearching), value: isSearching).allowsHitTesting(isSearching).accessibilityHidden(!isSearching)
                }
                .kiteFollows(.fade, timing: KiteTiming(from: 0.04, to: 0.28))
            }
            .foregroundStyle(Color.ink)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: stop) { if $0 != .full, isSearching { search(false) } }
        .task {
            guard Rehearsal.name == "nearby" else { return }
            await Rehearsal.run([
                ("full", { stop = .full }), ("half", { stop = Self.stops[1] }),
                ("low", { stop = Self.stops[0] }), ("half again", { stop = Self.stops[1] }),
            ])
        }
    }

    private func search(_ on: Bool) {
        withAnimation(.kite(.breeze)) { isSearching = on }
        guard on else {
            isTyping = false
            words = ""
            return
        }
        stop = .full
        // Loading the keyboard can hold the main thread, so the sheet travels first.
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            if isSearching { isTyping = true }
        }
    }

    /// The old list leaves before the new one comes, so they never show through each other.
    private func swap(after leaving: Bool) -> Animation {
        leaving ? .linear(duration: 0.1) : .kite(.breeze).delay(0.1)
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.system(size: 17, weight: .semibold))
                TextField("Find a place to fly", text: $words).focused($isTyping).submitLabel(.search)
                    .disabled(!isSearching)
                    .accessibilityHidden(!isSearching)
            }
            .padding(.horizontal, 16)
            .frame(height: 46)
            .background(Color.ink.opacity(0.07), in: Capsule())
            .overlay {
                // Until the search opens, the whole bar is one button.
                if !isSearching {
                    Button { search(true) } label: { Color.clear.contentShape(Capsule()) }
                        .accessibilityLabel("Find a place to fly")
                }
            }
            Button {
                search(false)
                stop = Self.stops[1]
            } label: {
                ZStack {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold))
                        .opacity(isSearching ? 1 : 0).scaleEffect(isSearching ? 1 : 0.5)
                    Rectangle().fill(Color.vermilion).frame(width: 20, height: 20)
                        .overlay(alignment: .topLeading) { Color.sun.frame(width: 10, height: 10) }
                        .overlay(alignment: .bottomTrailing) { Color.sun.frame(width: 10, height: 10) }
                        .rotationEffect(.degrees(45))
                        .opacity(isSearching ? 0 : 1).scaleEffect(isSearching ? 0.5 : 1)
                }
                .frame(width: 46, height: 46)
                .background(Color.ink.opacity(0.07), in: Circle())
            }
            // Not `disabled`: that would hand the focus back to the text field.
            .allowsHitTesting(isSearching)
            .accessibilityLabel("Close search")
            .accessibilityHidden(!isSearching)
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    private var mapButtons: some View {
        HStack(alignment: .bottom) {
            Label("14 km/h", systemImage: "wind").font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16).frame(height: 44).background(.white, in: Capsule())
            Spacer()
            VStack(spacing: 0) {
                Image(systemName: "map.fill").frame(width: 48, height: 46)
                Image(systemName: "location.fill").foregroundStyle(Color.sea).frame(width: 48, height: 46)
            }
            .background(.white, in: Capsule())
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    private var places: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                section("Your places") {
                    ScrollView(.horizontal) {
                        HStack(spacing: 18) {
                            ForEach(Place.saved) { place in
                                VStack(spacing: 6) {
                                    Image(systemName: place.icon).font(.system(size: 24, weight: .semibold))
                                        .foregroundStyle(place.color == .sun ? Color.ink : .white)
                                        .frame(width: 64, height: 64).background(place.color, in: Circle())
                                    Text(place.name).font(.footnote.weight(.semibold))
                                    Text(place.note).font(.caption).foregroundStyle(Color.ink.opacity(0.65))
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .scrollIndicators(.hidden)
                }
                section("Last week") { list(Place.recent) }
                section("Worth the trip") {
                    ScrollView(.horizontal) {
                        HStack(spacing: 14) {
                            ForEach(Place.trips) { place in
                                VStack(alignment: .leading, spacing: 3) {
                                    Spacer()
                                    Text(place.name).font(.display(19, .heavy))
                                    Text(place.note).font(.footnote).opacity(0.85)
                                }
                                .foregroundStyle(place.color == .sun ? Color.ink : .white)
                                .padding(18)
                                .frame(width: 184, height: 190, alignment: .leading)
                                .background { TripArt(color: place.color, peak: Double(place.name.count % 5)) }
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 60)
        }
        .scrollIndicators(.hidden)
    }

    private var results: some View {
        VStack(alignment: .leading, spacing: 12) {
            section("Close by") { list(Place.kinds) }
            Spacer()
        }
        .padding(.top, 10)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.display(17)).padding(.horizontal, 20)
            content()
        }
    }

    private func list(_ places: [Place]) -> some View {
        VStack(spacing: 0) {
            ForEach(places) { place in
                HStack(spacing: 14) {
                    Image(systemName: place.icon).font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(place.color == .sun ? Color.ink : .white)
                        .frame(width: 36, height: 36).background(place.color, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.name).font(.body.weight(.semibold))
                        if !place.note.isEmpty { Text(place.note).font(.footnote).foregroundStyle(Color.ink.opacity(0.65)) }
                    }
                    Spacer()
                }
                .frame(height: 58)
                .padding(.horizontal, 16)
                if place.id != places.last?.id { Divider().padding(.leading, 66) }
            }
        }
        .background(Color.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 20)
    }
}

private struct Place: Identifiable {
    let name, note, icon: String
    let color: Color
    var id: String { name }

    static let saved = [
        Place(name: "Home", note: "Calm", icon: "house.fill", color: .sea),
        Place(name: "The dyke", note: "2 km", icon: "wind", color: .vermilion),
        Place(name: "North hill", note: "5 km", icon: "mountain.2.fill", color: .ink),
        Place(name: "Long beach", note: "9 km", icon: "beach.umbrella.fill", color: .sun),
        Place(name: "School", note: "1 km", icon: "graduationcap.fill", color: .sea),
    ]
    static let recent = [
        Place(name: "Paper & Spar", note: "Kite shop, open until 18:00", icon: "scissors", color: .vermilion),
        Place(name: "East meadow", note: "Steady wind until dusk", icon: "leaf.fill", color: .sea),
    ]
    static let trips = [
        Place(name: "Salt flats", note: "Nothing in the way", icon: "", color: .sea),
        Place(name: "Windmill row", note: "Best in October", icon: "", color: .vermilion),
        Place(name: "Old airfield", note: "Room for big ones", icon: "", color: .sun),
    ]
    static let kinds = [
        Place(name: "Beaches", note: "", icon: "beach.umbrella.fill", color: .sun),
        Place(name: "Hills", note: "", icon: "mountain.2.fill", color: .ink),
        Place(name: "Open fields", note: "", icon: "leaf.fill", color: .sea),
        Place(name: "Kite shops", note: "", icon: "scissors", color: .vermilion),
        Place(name: "Coffee", note: "", icon: "cup.and.saucer.fill", color: .ink),
        Place(name: "Parking", note: "", icon: "car.fill", color: .sea),
    ]
}

private struct TripArt: View {
    let color: Color
    let peak: Double

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(color))
            let light = GraphicsContext.Shading.color(.white.opacity(0.22))
            let x = size.width * (0.45 + peak * 0.08)
            context.fill(Path(ellipseIn: CGRect(x: x, y: 18, width: 62, height: 62)), with: light)
            context.fill(Path { path in
                path.addLines([CGPoint(x: 0, y: 118), CGPoint(x: x * 0.7, y: 66), CGPoint(x: size.width, y: 112),
                               CGPoint(x: size.width, y: size.height), CGPoint(x: 0, y: size.height)])
            }, with: .color(.black.opacity(0.12)))
        }
    }
}

private struct ParkMap: View {
    var body: some View {
        Canvas { context, size in
            let (w, h) = (size.width, size.height)
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: w * x, y: h * y) }
            // Drawn taller than the screen, because the map moves with the sheet.
            context.fill(Path(CGRect(x: 0, y: -200, width: w, height: h + 400)), with: .color(Color(red: 0.97, green: 0.94, blue: 0.86)))
            let grass = GraphicsContext.Shading.color(Color(red: 0.72, green: 0.84, blue: 0.62))
            for (x, y, fw, fh) in [(-0.05, 0.02, 0.42, 0.17), (0.56, 0.24, 0.5, 0.13), (0.06, 0.40, 0.34, 0.12), (0.52, 0.60, 0.36, 0.16), (-0.1, 0.74, 0.4, 0.2)] {
                context.fill(Path(roundedRect: CGRect(x: w * x, y: h * y, width: w * fw, height: h * fh), cornerRadius: 26), with: grass)
            }
            let river = Path { path in
                path.move(to: at(1.1, -0.05))
                path.addCurve(to: at(0.46, 0.36), control1: at(0.72, 0.06), control2: at(0.50, 0.18))
                path.addCurve(to: at(-0.1, 0.70), control1: at(0.42, 0.52), control2: at(0.14, 0.54))
            }
            context.stroke(river, with: .color(.sky), lineWidth: 46)
            let round = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
            let roads = [
                [at(-0.1, 0.23), at(0.40, 0.21), at(1.1, 0.42)], [at(0.22, -0.2), at(0.40, 0.21), at(0.47, 0.56), at(0.36, 1.2)],
                [at(-0.1, 0.36), at(0.44, 0.38)], [at(0.47, 0.56), at(1.1, 0.54)], [at(0.92, -0.2), at(0.86, 0.33), at(0.94, 1.2)],
                [at(-0.1, 0.72), at(0.43, 0.74), at(1.1, 0.80)],
            ].map { points in Path { $0.addLines(points) } }
            for road in roads { context.stroke(road, with: .color(Color.ink.opacity(0.10)), style: round(15)) }
            for road in roads { context.stroke(road, with: .color(.white), style: round(12)) }
            for (name, point) in [("East meadow", at(0.77, 0.275)), ("North hill", at(0.20, 0.165)), ("The dyke", at(0.23, 0.455)), ("School field", at(0.70, 0.68))] {
                context.draw(Text(name).font(.footnote.weight(.semibold)).foregroundStyle(Color.ink.opacity(0.75)), at: point)
            }
            for (x, y, color) in [(0.62, 0.19, Color.vermilion), (0.23, 0.42, .sea), (0.70, 0.64, .vermilion)] {
                let c = at(x, y)
                context.fill(Path { $0.addLines([CGPoint(x: c.x, y: c.y - 17), CGPoint(x: c.x + 13, y: c.y), CGPoint(x: c.x, y: c.y + 17), CGPoint(x: c.x - 13, y: c.y)]) }, with: .color(color))
            }
        }
        .accessibilityLabel("Map with places to fly a kite")
    }
}
