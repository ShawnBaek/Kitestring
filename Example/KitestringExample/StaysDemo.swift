import KitestringUI
import SwiftUI

/// A card grows into its page, and the list behind goes out of focus.
struct StaysDemo: View {
    @State private var selected: Stay?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 20) {
                    BackButton().shadow(color: .ink.opacity(0.14), radius: 8, y: 2)
                    Text("Where to land").font(.display(30, .heavy))
                }
                .padding(.horizontal, 20)
                shelf("By the water", Array(Stay.all.prefix(3)), width: 288)
                shelf("Under a big sky", Array(Stay.all.suffix(3)), width: 186)
            }
            .foregroundStyle(Color.ink)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .background(Color.white.ignoresSafeArea())
        .zoomCover(item: $selected, preparing: Rehearsal.isCold ? nil : Stay.all.first, motion: Rehearsal.motion, haptics: true) { stay in
            StayPage(stay: stay) { selected = nil }.background(ProgressProbe())
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard Rehearsal.name == "stays" else { return }
            await Rehearsal.run([
                ("open", { selected = Stay.all[0] }), ("close", { selected = nil }),
                ("open small", { selected = Stay.all[4] }), ("close small", { selected = nil }),
            ], pause: 1.4)
        }
    }

    private func shelf(_ title: String, _ stays: [Stay], width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.display(19)).padding(.horizontal, 20)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(stays) { stay in
                        Button { selected = stay } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Photo(stay.photo)
                                    .frame(width: width, height: width * 200 / 186)
                                    .zoomSource(stay.id, radius: 24)
                                    .padding(.bottom, 6)
                                HStack {
                                    Text(stay.name).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Label(stay.rating, systemImage: "star.fill").labelStyle(Rating()).font(.footnote)
                                }
                                Text(stay.place).font(.footnote).foregroundStyle(Color.ink.opacity(0.65))
                                Text("\(Text(stay.price).bold()) a night").font(.footnote)
                            }
                            .lineLimit(1)
                            .frame(width: width)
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
                Photo(stay.photo).aspectRatio(186 / 200, contentMode: .fit)
                VStack(spacing: 20) {
                    VStack(spacing: 6) {
                        Text(stay.name).font(.display(25, .heavy)).multilineTextAlignment(.center)
                        Text(stay.place).font(.subheadline).foregroundStyle(Color.ink.opacity(0.65))
                        Label("\(stay.rating), \(stay.reviews) reviews", systemImage: "star.fill").labelStyle(Rating())
                            .font(.subheadline.weight(.medium)).padding(.top, 4)
                    }
                    if isLoaded { details.transition(.opacity) } else { TypingDots().padding(.top, 24) }
                }
                .frame(maxWidth: .infinity)
                .showWithProgress(.fade, timing: KiteTiming(from: 0.45, to: 0.95))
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
            .showWithProgress(.fade, timing: KiteTiming(from: 0.6))
            .padding(.leading, 20)
            .padding(.top, 6)
        }
        .task {
            try? await Task.sleep(for: .seconds(0.9))
            withAnimation(.breeze) { isLoaded = true }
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

private struct Rating: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

struct Stay: Identifiable {
    let id: Int
    let name, place, price, rating: String
    let reviews: Int
    let note: String
    let reasons: [(icon: String, title: String, text: String)]
    var photo: String { "stay-\(id)" }

    static let all = [
        Stay(id: 0, name: "The Boathouse", place: "Lake house, Dolomites", price: "€140", rating: "4.96", reviews: 212,
             note: "One wooden boat, one stove, and the whole lake to yourself before breakfast.",
             reasons: [("sailboat", "The boat is yours", "Oars are by the door"),
                       ("cup.and.saucer", "Breakfast on the deck", "Served until eleven")]),
        Stay(id: 1, name: "The Long Pool", place: "Garden villa, Bali", price: "€95", rating: "4.89", reviews: 348,
             note: "A swing, a frangipani tree and cold water, all three steps from bed.",
             reasons: [("figure.pool.swim", "Open at night", "Lit from below until one"),
                       ("leaf", "A garden for every room", "With an outdoor shower")]),
        Stay(id: 2, name: "Salt House", place: "Water villa, Maldives", price: "€220", rating: "4.93", reviews: 167,
             note: "The tide comes in under the floor. You will hear it when you wake.",
             reasons: [("sunset", "West-facing deck", "Sunset over open water"),
                       ("fish", "Swim from the steps", "Masks are in the hall")]),
        Stay(id: 3, name: "Ridge Cabin", place: "Cabin, Dolomites", price: "€160", rating: "4.98", reviews: 94,
             note: "You walk the last hour. Everything you need is already there.",
             reasons: [("mountain.2", "Below the big wall", "Best before eight in the morning"),
                       ("moon.stars", "No lights around", "Bring a warm blanket")]),
        Stay(id: 4, name: "Tower Nine", place: "City hotel, Seoul", price: "€110", rating: "4.87", reviews: 530,
             note: "Rooms start at the twentieth floor and look west.",
             reasons: [("sunset", "West-facing windows", "Sunset from every bed"),
                       ("tram", "On top of the station", "Line two, exit four")]),
        Stay(id: 5, name: "Dune Tents", place: "Camp, Sahara", price: "€85", rating: "4.91", reviews: 276,
             note: "Two rows of tents, a path of lanterns, and then only sand.",
             reasons: [("flame", "Dinner by the fire", "Cooked in the sand"),
                       ("sparkles", "Clear skies", "Three hundred nights a year")]),
    ]
}
