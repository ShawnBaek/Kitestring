import KitestringUI
import SwiftUI

struct PlayerDemo: View {
    @State private var isOpen = false
    @State private var isPlaying = true
    @State private var current = Track.all[0]

    /// The words follow a little later, so they never cross the cover.
    private let wordTiming = KiteTiming(curve: .easeIn)

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                library
                // The library is the page; the player morphs above it.
                KiteMorph(isOpen: $isOpen, travel: proxy.size.height - 60, motion: Rehearsal.motion, haptics: true) {
                    mini
                        .padding(.horizontal, 12)
                        .padding(.bottom, max(proxy.safeAreaInsets.bottom, 12))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                } to: {
                    full(insets: proxy.safeAreaInsets)
                }
                .ignoresSafeArea()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        // White status bar on every page. Hiding it instead would hold the screen as the player starts to move.
        .preferredColorScheme(.dark)
        .task {
            guard Rehearsal.name == "player" else { return }
            await Rehearsal.run([("open", { isOpen = true }), ("close", { isOpen = false })], pause: 1.4)
        }
    }

    private var library: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                BackButton()
                Text("Evening walk").font(.display(30, .heavy))
                ForEach(Track.all) { track in
                    Button { current = track } label: {
                        HStack(spacing: 14) {
                            Photo(track.photo).frame(width: 58, height: 58)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(track.title).font(.headline)
                                Text(track.artist).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(track.length).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SoftPress())
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 110)
        }
        .background(Color(red: 0.05, green: 0.06, blue: 0.07))
    }

    private var mini: some View {
        HStack(spacing: 12) {
            Photo(current.photo)
                .matchedID("cover", surface: KiteSurface(radius: 9))
                .frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(current.title).font(.system(size: 16, weight: .semibold)).matchedID("title", timing: wordTiming)
                Text(current.artist).font(.system(size: 13)).opacity(0.7).matchedID("artist", timing: wordTiming)
            }
            Spacer(minLength: 0)
            playButton(size: 20).frame(width: 44, height: 44).matchedID("play")
        }
        .foregroundStyle(.white)
        .padding(9)
        .matchedBackground("card", KiteSurface(
            current.shade, radius: 20, shadowColor: .black.opacity(0.5), shadowRadius: 16, shadowY: 8
        ))
        .contentShape(Rectangle())
        .onTapGesture { isOpen = true }
    }

    private func full(insets: EdgeInsets) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { isOpen = false } label: {
                Image(systemName: "chevron.down").font(.system(size: 20, weight: .bold)).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close player")
            .matchedID("close", timing: KiteTiming(from: 0.4))
            .padding(.leading, -12)
            Spacer(minLength: 12)
            Photo(current.photo)
                .matchedID("cover", surface: KiteSurface(
                    radius: 28, shadowColor: .black.opacity(0.4), shadowRadius: 30, shadowY: 18
                ))
                .aspectRatio(1, contentMode: .fit)
            Spacer(minLength: 24)
            Text(current.title).font(.display(30, .heavy)).matchedID("title", timing: wordTiming)
            Text(current.artist).font(.system(size: 19)).opacity(0.7).matchedID("artist", timing: wordTiming).padding(.top, 4)
            Scrubber(length: current.length)
                .matchedID("scrubber", timing: KiteTiming(from: 0.7))
                .padding(.top, 28)
            HStack {
                skip(-1, "backward.fill").matchedID("back", timing: KiteTiming(from: 0.2))
                Spacer()
                playButton(size: 46).frame(width: 88, height: 88).matchedID("play")
                Spacer()
                skip(1, "forward.fill").matchedID("next", timing: KiteTiming(from: 0.2))
            }
            .padding(.horizontal, 26)
            .padding(.top, 14)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 28)
        .padding(.top, insets.top)
        .padding(.bottom, insets.bottom + 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .matchedBackground("card", KiteSurface(current.shade, radius: 44))
    }

    private func playButton(size: CGFloat) -> some View {
        Button {
            isPlaying.toggle()
            Haptic.light.play()
        } label: {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: size))
                .contentTransition(.symbolEffect(.replace))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(SoftPress())
        .accessibilityLabel(isPlaying ? "Pause" : "Play")
    }

    private func skip(_ step: Int, _ icon: String) -> some View {
        Button {
            let index = Track.all.firstIndex(of: current) ?? 0
            current = Track.all[(index + step + Track.all.count) % Track.all.count]
        } label: {
            Image(systemName: icon).font(.system(size: 28)).frame(width: 56, height: 56)
        }
        .buttonStyle(SoftPress())
        .accessibilityLabel(step > 0 ? "Next" : "Previous")
    }
}

private struct Scrubber: View {
    let length: String
    @State private var played = 0.38

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule().fill(.white).frame(width: proxy.size.width * played)
                }
                .frame(height: 6)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged {
                    played = normalized($0.location.x, from: 0, to: proxy.size.width)
                })
            }
            .frame(height: 24)
            HStack {
                Text(time(played))
                Spacer()
                Text(length)
            }
            .font(.footnote.monospacedDigit())
            .opacity(0.7)
        }
    }

    private func time(_ part: Double) -> String {
        let pieces = length.split(separator: ":").compactMap { Int($0) }
        let seconds = Int(Double(pieces[0] * 60 + pieces[1]) * part)
        return "\(seconds / 60):" + String(format: "%02d", seconds % 60)
    }
}

private struct Track: Identifiable, Equatable {
    let id: Int
    let title, artist, length: String
    /// A dark tone taken from the cover.
    let shade: Color
    var photo: String { "cover-\(id)" }

    static let all = [
        Track(id: 0, title: "Loose Thread", artist: "Paper Harbour", length: "3:42", shade: Color(red: 0.02, green: 0.25, blue: 0.27)),
        Track(id: 1, title: "North Wind, Slowly", artist: "Ada Morrow", length: "4:18", shade: Color(red: 0.09, green: 0.18, blue: 0.16)),
        Track(id: 2, title: "Rooftop", artist: "The Low Tides", length: "2:57", shade: Color(red: 0.17, green: 0.13, blue: 0.24)),
        Track(id: 3, title: "Everything Lifts", artist: "Paper Harbour", length: "5:06", shade: Color(red: 0.25, green: 0.09, blue: 0.14)),
        Track(id: 4, title: "Long Way Down", artist: "Milo Verne", length: "3:21", shade: Color(red: 0.07, green: 0.12, blue: 0.14)),
    ]
}

#Preview { NavigationStack { PlayerDemo() } }
