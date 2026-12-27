import KitestringUI
import SwiftUI

/// A picture leaves the grid, fills the screen, and goes back to its own gap.
struct PinsDemo: View {
    @State private var selected: Pin?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                BackButton().shadow(color: .ink.opacity(0.14), radius: 8, y: 2)
                Text("Pins").font(.display(30, .heavy))
                HStack(alignment: .top, spacing: 10) {
                    column(Pin.all.filter { $0.id % 2 == 0 })
                    column(Pin.all.filter { $0.id % 2 == 1 })
                }
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 12)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .background(Color.white.ignoresSafeArea())
        .zoomCover(item: $selected, preparing: Rehearsal.isCold ? nil : Pin.all.first, backdrop: .cleared, haptics: true) { pin in
            PinPage(pin: pin) { selected = nil }.background(ProgressProbe())
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard Rehearsal.name == "posters" else { return }
            await Rehearsal.run([("open", { selected = Pin.all[3] }), ("close", { selected = nil })])
        }
    }

    private func column(_ pins: [Pin]) -> some View {
        VStack(spacing: 10) {
            ForEach(pins) { pin in
                Button { selected = pin } label: {
                    Photo(pin.photo).aspectRatio(pin.ratio, contentMode: .fit).zoomSource(pin.id, radius: 18)
                }
                .buttonStyle(SoftPress())
                .accessibilityLabel(pin.title)
            }
        }
    }
}

private struct PinPage: View {
    let pin: Pin
    let close: () -> Void
    @State private var isSaved = false
    @State private var likes = 128

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Photo(pin.photo).aspectRatio(pin.ratio, contentMode: .fit)
                    .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 30, bottomTrailingRadius: 30, style: .continuous))
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 10) {
                        Button { likes += 1; Haptic.light.play() } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "heart.fill").foregroundStyle(Color.vermilion)
                                RollingNumber(Double(likes), format: .number)
                            }
                            .font(.headline).frame(height: 48)
                        }
                        Spacer()
                        Button { withAnimation(.breeze) { isSaved.toggle() }; Haptic.success.play() } label: {
                            Text(isSaved ? "Saved" : "Save").font(.headline)
                                .foregroundStyle(.white).padding(.horizontal, 24).frame(height: 48)
                                .background(isSaved ? Color.ink : .vermilion, in: Capsule())
                        }
                    }
                    .buttonStyle(SoftPress())
                    Text(pin.title).font(.display(21))
                    Text(pin.note).foregroundStyle(Color.ink.opacity(0.65))
                    HStack(spacing: 12) {
                        Text(pin.by.prefix(1)).font(.headline).frame(width: 44, height: 44).background(Color.sky, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pin.by).font(.subheadline.weight(.semibold))
                            Text("Photographer, Unsplash").font(.footnote).foregroundStyle(Color.ink.opacity(0.65))
                        }
                    }
                }
                .padding(20)
                .showWithProgress(.rise, timing: KiteTiming(from: 0.5))
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .foregroundStyle(Color.ink)
        .background(.white)
        .overlay(alignment: .topTrailing) {
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.ink).frame(width: 44, height: 44).background(.white, in: Circle())
            }
            .accessibilityLabel("Close")
            .showWithProgress(.fade, timing: KiteTiming(from: 0.6))
            .padding(.trailing, 16)
            .padding(.top, 6)
        }
    }
}

struct Pin: Identifiable {
    let id: Int
    let title, note, by: String
    let ratio: CGFloat
    var photo: String { "pin-\(id)" }

    static let all = [
        Pin(id: 0, title: "Poppy, from below", note: "Lie down in the grass and wait for the sun to come through.", by: "Darren Richardson", ratio: 0.66),
        Pin(id: 1, title: "Six sides, all the way down", note: "Lean over the rail and look straight at the middle.", by: "Faris Mohammed", ratio: 0.95),
        Pin(id: 2, title: "Yellow on red", note: "Three flowers, one vase, and no more than three colours.", by: "Townsend Walton", ratio: 0.9),
        Pin(id: 3, title: "First one up", note: "They leave before six, while the air is still cold.", by: "Timur Kozmenko", ratio: 0.62),
        Pin(id: 4, title: "Two kites", note: "Steady wind, a long string, and nowhere to be.", by: "Connor Gan", ratio: 0.72),
        Pin(id: 5, title: "Four in the afternoon", note: "Turn the chair to the window and leave the blinds half open.", by: "Afif Ramdhasuma", ratio: 0.8),
    ]
}
