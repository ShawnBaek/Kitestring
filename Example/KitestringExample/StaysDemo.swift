import Kitestring
import SwiftUI

/// A card grows into its page, and the list behind goes out of focus.
struct StaysDemo: View {
    @State private var selected: Stay?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 20) {
                    BackButton()
                    Text("Where to land").font(.display(30, .heavy))
                }
                .padding(.horizontal, 20)
                shelf("By the water", Array(Stay.all.prefix(3)))
                shelf("Up in the wind", Array(Stay.all.suffix(3)))
            }
            .foregroundStyle(Color.ink)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .background(Color.cloud.ignoresSafeArea())
        .kiteZoom(item: $selected, preparing: Rehearsal.isCold ? nil : Stay.all.first, motion: Rehearsal.motion, haptics: true) { stay in
            StayPage(stay: stay) { selected = nil }.background(ProgressProbe())
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard Rehearsal.name == "stays" else { return }
            await Rehearsal.run([("open", { selected = Stay.all[4] }), ("close", { selected = nil })], pause: 1.4)
        }
    }

    private func shelf(_ title: String, _ stays: [Stay]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.display(19)).padding(.horizontal, 20)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(stays) { stay in
                        Button { selected = stay } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                StayArt(stay: stay)
                                    .frame(width: 186, height: 200)
                                    .kiteSource(stay.id, radius: 24)
                                    .padding(.bottom, 6)
                                Text(stay.name).font(.subheadline.weight(.semibold))
                                Text("\(stay.price) a night").font(.footnote).foregroundStyle(Color.ink.opacity(0.65))
                            }
                        }
                        .buttonStyle(SoftPress())
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }
}

private struct StayPage: View {
    let stay: Stay
    let close: () -> Void
    @State private var isLoaded = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // The same shape as on the card, so the picture never jumps.
                StayArt(stay: stay).aspectRatio(186 / 200, contentMode: .fit)
                VStack(spacing: 20) {
                    VStack(spacing: 6) {
                        Text(stay.name).font(.display(25, .heavy)).multilineTextAlignment(.center)
                        Text(stay.place).font(.subheadline).foregroundStyle(Color.ink.opacity(0.65))
                    }
                    if isLoaded { details.transition(.opacity) } else { TypingDots().padding(.top, 24) }
                }
                .frame(maxWidth: .infinity)
                .kiteFollows(.fade, timing: KiteTiming(from: 0.45, to: 0.95))
                .padding(24)
                .padding(.top, 6)
                .frame(maxWidth: .infinity, minHeight: 480, alignment: .top)
                .background(.white, in: UnevenRoundedRectangle(
                    topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous
                ))
                .padding(.top, -36)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .foregroundStyle(Color.ink)
        .background(.white)
        .overlay(alignment: .topLeading) {
            Button(action: close) {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 44, height: 44).background(.white, in: Circle())
            }
            .accessibilityLabel("Back")
            .kiteFollows(.fade, timing: KiteTiming(from: 0.6))
            .padding(.leading, 20)
            .padding(.top, 6)
        }
        .task {
            try? await Task.sleep(for: .seconds(0.9))
            withAnimation(.kite(.breeze)) { isLoaded = true }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(stay.note).font(.body).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            Divider()
            ForEach(stay.reasons, id: \.title) { reason in
                HStack(alignment: .top, spacing: 16) {
                    Image(systemName: reason.icon).font(.system(size: 20)).foregroundStyle(Color.sea).frame(width: 30)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(reason.title).font(.headline)
                        Text(reason.text).font(.subheadline).foregroundStyle(Color.ink.opacity(0.65))
                    }
                }
            }
            Text("Reserve for \(stay.price)").font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).frame(height: 54)
                .background(Color.vermilion, in: Capsule())
                .padding(.top, 4)
        }
    }
}

struct Stay: Identifiable {
    let id: Int
    let name, place, price, note: String
    let reasons: [(icon: String, title: String, text: String)]

    static let all = [
        Stay(id: 0, name: "Pier Six", place: "Harbour house, Lisbon", price: "€140",
             note: "Three rooms on stilts. The tide comes in under the floor.",
             reasons: [("ferry", "Two minutes to the ferry", "Boats leave every half hour"),
                       ("cup.and.saucer", "Breakfast on the deck", "Served until eleven")]),
        Stay(id: 1, name: "The Long Pool", place: "Garden hotel, Bali", price: "€95",
             note: "Forty metres of water between two walls of palms.",
             reasons: [("figure.pool.swim", "Open at night", "Lit from below until one"),
                       ("leaf", "A garden for every room", "With an outdoor shower")]),
        Stay(id: 2, name: "Salt House", place: "Cottage, Skagen", price: "€120",
             note: "The last house before the two seas meet.",
             reasons: [("wind", "Steady wind", "Fifteen knots most afternoons"),
                       ("fireplace", "A real stove", "Wood is in the shed")]),
        Stay(id: 3, name: "Ridge Cabin", place: "Cabin, Dolomites", price: "€160",
             note: "You walk the last hour. Everything you need is already there.",
             reasons: [("mountain.2", "Above the clouds", "Best before eight in the morning"),
                       ("moon.stars", "No lights around", "Bring a warm blanket")]),
        Stay(id: 4, name: "Tower Nine", place: "City hotel, Seoul", price: "€110",
             note: "Rooms start at the twentieth floor and look west.",
             reasons: [("sunset", "West-facing windows", "Sunset from every bed"),
                       ("tram", "On top of the station", "Line two, exit four")]),
        Stay(id: 5, name: "Dune Tents", place: "Camp, Merzouga", price: "€85",
             note: "Six tents and one very long dune.",
             reasons: [("flame", "Dinner by the fire", "Cooked in the sand"),
                       ("sparkles", "Clear skies", "Three hundred nights a year")]),
    ]
}

/// Each stay is a small poster built from the palette of the app.
struct StayArt: View {
    let stay: Stay

    var body: some View {
        Canvas { context, size in
            let (w, h) = (size.width, size.height)
            func fill(_ path: Path, _ color: Color) { context.fill(path, with: .color(color)) }
            func box(_ x: Double, _ y: Double, _ bw: Double, _ bh: Double, _ color: Color) {
                fill(Path(CGRect(x: w * x, y: h * y, width: w * bw, height: h * bh)), color)
            }
            func shape(_ color: Color, _ points: [(Double, Double)]) {
                fill(Path { $0.addLines(points.map { CGPoint(x: w * $0.0, y: h * $0.1) }); $0.closeSubpath() }, color)
            }
            func disc(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
                fill(Path(ellipseIn: CGRect(x: w * (x - r), y: h * y - w * r, width: w * r * 2, height: w * r * 2)), color)
            }
            let night = Color.ink, leaf = Color(red: 0.13, green: 0.45, blue: 0.36)
            switch stay.id {
            case 0:
                box(0, 0, 1, 1, .sun); disc(0.72, 0.30, 0.15, .vermilion); box(0, 0.62, 1, 0.38, .sea)
                shape(night, [(0.10, 0.42), (0.34, 0.26), (0.58, 0.42)]); box(0.14, 0.42, 0.40, 0.18, .cloud)
                box(0.20, 0.47, 0.08, 0.13, .vermilion); box(0.36, 0.47, 0.11, 0.07, .sea)
                for post in 0..<4 { box(0.15 + Double(post) * 0.12, 0.60, 0.022, 0.20, night) }
                for wave in 0..<4 { box(0.08 + Double(wave) * 0.23, 0.84 + Double(wave % 2) * 0.05, 0.14, 0.012, .sky) }
            case 1:
                box(0, 0, 1, 1, .sky); disc(0.5, 0.20, 0.11, .cloud)
                shape(leaf, [(0, 0.12), (0.42, 0.42), (0.10, 1), (0, 1)]); shape(leaf, [(1, 0.12), (0.58, 0.42), (0.90, 1), (1, 1)])
                shape(.sea, [(0.42, 0.42), (0.58, 0.42), (0.92, 1), (0.08, 1)])
                shape(.sky, [(0.47, 0.42), (0.50, 0.42), (0.44, 1), (0.30, 1)])
                shape(night, [(0, 0.44), (0.22, 0.62), (0, 0.90)]); shape(night, [(1, 0.40), (0.78, 0.60), (1, 0.90)])
            case 2:
                box(0, 0, 1, 1, .cloud); box(0, 0.50, 1, 0.16, .sea); box(0, 0.64, 1, 0.36, .sun)
                shape(.vermilion, [(0.26, 0.44), (0.52, 0.22), (0.78, 0.44)]); box(0.32, 0.44, 0.40, 0.28, .white)
                box(0.47, 0.55, 0.10, 0.17, night); box(0.37, 0.50, 0.07, 0.07, .sky); box(0.60, 0.50, 0.07, 0.07, .sky)
                box(0.62, 0.24, 0.05, 0.13, night)
            case 3:
                box(0, 0, 1, 1, .sky); shape(.sea, [(0, 0.62), (0.34, 0.14), (0.72, 0.62)])
                shape(.cloud, [(0.243, 0.277), (0.34, 0.14), (0.447, 0.277), (0.34, 0.33)])
                shape(night, [(0.30, 0.72), (0.78, 0.26), (1, 0.50), (1, 1), (0, 1), (0, 0.80)])
                shape(.vermilion, [(0.42, 0.66), (0.56, 0.52), (0.70, 0.66)]); box(0.46, 0.66, 0.20, 0.13, .sun)
                box(0.53, 0.70, 0.06, 0.09, night)
            case 4:
                box(0, 0, 1, 1, .vermilion); disc(0.28, 0.44, 0.19, .sun)
                box(0, 0.58, 0.30, 0.42, .sea); box(0.74, 0.48, 0.26, 0.52, .sea); box(0.36, 0.14, 0.34, 0.86, night)
                for row in 0..<9 { for column in 0..<3 where (row * 3 + column) % 4 != 1 {
                    box(0.41 + Double(column) * 0.09, 0.20 + Double(row) * 0.085, 0.055, 0.04, .sun)
                } }
            default:
                box(0, 0, 1, 1, night)
                for star in 0..<14 { disc(Double(star * 37 % 100) / 100, Double(star * 23 % 46) / 100, 0.007, .cloud) }
                disc(0.76, 0.20, 0.08, .cloud); shape(.vermilion, [(0, 0.62), (0.62, 0.40), (1, 0.66), (1, 1), (0, 1)])
                shape(.sun, [(0, 0.80), (0.40, 0.66), (1, 0.86), (1, 1), (0, 1)])
                shape(.cloud, [(0.16, 0.80), (0.29, 0.56), (0.42, 0.80)]); shape(night, [(0.25, 0.80), (0.29, 0.66), (0.33, 0.80)])
            }
        }
        .accessibilityHidden(true)
    }
}
