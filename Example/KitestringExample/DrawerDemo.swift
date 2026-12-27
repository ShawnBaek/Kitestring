import KitestringUI
import SwiftUI

/// The page slides aside with the finger, and the menu arrives row by row.
struct DrawerDemo: View {
    @State private var isOpen = false
    @State private var club = Club.all[0]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        KiteDrawer(isOpen: $isOpen, haptics: true) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Kite clubs").font(.display(24, .heavy)).padding(.leading, 12).padding(.bottom, 14)
                ForEach(Array(Club.all.enumerated()), id: \.element.id) { index, item in
                    Button {
                        club = item
                        isOpen = false
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.icon).font(.system(size: 15, weight: .bold))
                                .foregroundStyle(item.color == .sun ? Color.ink : .white)
                                .frame(width: 38, height: 38).background(item.color, in: Diamond())
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.name).font(.headline)
                                Text(item.place).font(.footnote).foregroundStyle(Color.ink.opacity(0.65))
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 60)
                        .background(Color.ink.opacity(item.id == club.id ? 0.08 : 0), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(SoftPress())
                    .kiteFollows(Kite(offsetX: -14, offsetY: 10), timing: .step(index))
                }
                Spacer()
                Button("All demos", systemImage: "chevron.left") { dismiss() }
                    .font(.headline).frame(height: 44).padding(.leading, 12)
                    .kiteFollows(.fade, timing: .step(Club.all.count))
            }
            .foregroundStyle(Color.ink)
            .padding(.leading, 12)
            .padding(.trailing, 20)
            .padding(.vertical, 16)
        } page: {
            feed
        }
        .background(Color.sky.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard Rehearsal.name == "clubs" else { return }
            await Rehearsal.run([("open", { isOpen = true }), ("close", { isOpen = false })])
        }
    }

    private var feed: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text(club.name).font(.display(30, .heavy))
                ForEach(club.posts, id: \.text) { post in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(post.name).font(.headline)
                            Spacer()
                            Text(post.time).font(.footnote).foregroundStyle(Color.ink.opacity(0.65))
                        }
                        Text(post.text).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .padding(.top, 48)
        }
        .foregroundStyle(Color.ink)
        .background(Color.cloud.ignoresSafeArea())
        .overlay(alignment: .topLeading) {
            Button { isOpen = true } label: {
                Image(systemName: "line.3.horizontal").font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.ink).frame(width: 44, height: 44).background(.white, in: Circle())
            }
            .accessibilityLabel("Menu")
            .padding(.leading, 20)
            .padding(.top, 8)
        }
    }
}

private struct Club: Identifiable {
    let id: Int
    let name, place, icon: String
    let color: Color
    let posts: [(name: String, time: String, text: String)]

    static let all = [
        Club(id: 0, name: "Beach fliers", place: "Every Sunday, low tide", icon: "beach.umbrella.fill", color: .vermilion, posts: [
            ("Hana", "14:20", "The wind turned. Come to the north end, past the last lifeguard tower."),
            ("Theo", "13:05", "I have two spare lines and a repair kit in the red bag."),
            ("Inés", "11:48", "Parking is full by noon. The bus stops right at the dunes."),
            ("Noor", "Yesterday", "Thanks for the help with the big one. It flew for three hours!"),
            ("Theo", "Yesterday", "Found a blue reel near the showers. Is it yours?"),
        ]),
        Club(id: 1, name: "Night kites", place: "Lights on after dark", icon: "moon.stars.fill", color: .ink, posts: [
            ("Milo", "21:10", "New batteries are in. Forty minutes of light on one charge."),
            ("Ada", "20:32", "We meet at the hill behind the station at ten."),
        ]),
        Club(id: 2, name: "Workshop", place: "Paper, bamboo, glue", icon: "scissors", color: .sun, posts: [
            ("Ada", "16:00", "Saturday we build the six-sided one. Bring a sharp knife."),
            ("Hana", "09:15", "The bamboo arrived. It has to soak overnight."),
        ]),
        Club(id: 3, name: "Hill crew", place: "Long lines, strong wind", icon: "mountain.2.fill", color: .sea, posts: [
            ("Inés", "08:40", "Twenty knots at the top. Gloves, please."),
        ]),
    ]
}
