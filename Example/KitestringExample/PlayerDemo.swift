import Kitestring
import SwiftUI

struct PlayerDemo: View {
    @State private var isOpen = false
    @State private var isPlaying = true
    @State private var current = Track.all[0]

    /// The words follow a little later, so they never cross the cover.
    private let wordTiming = KiteTiming(curve: .easeIn)
    private let night = Color(red: 0.08, green: 0.09, blue: 0.14)

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                library
                // The library is the page; the player morphs above it.
                KiteMorph(isOpen: $isOpen, travel: proxy.size.height - 60, haptics: true) {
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
        .statusBarHidden(isOpen)
    }

    private var library: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                BackButton()
                Text("Evening walk").font(.display(30, .heavy))
                ForEach(Track.all) { track in
                    Button { current = track } label: {
                        HStack(spacing: 14) {
                            Cover(track: track).frame(width: 58, height: 58)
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
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 110)
        }
        .background(Color.cloud)
    }

    private var mini: some View {
        HStack(spacing: 12) {
            Cover(track: current)
                .kiteID("cover", surface: KiteSurface(radius: 9))
                .frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(current.title).font(.system(size: 16, weight: .semibold)).kiteID("title", timing: wordTiming)
                Text(current.artist).font(.system(size: 13)).opacity(0.7).kiteID("artist", timing: wordTiming)
            }
            Spacer(minLength: 0)
            playButton(size: 20).frame(width: 44, height: 44).kiteID("play")
        }
        .foregroundStyle(.white)
        .padding(9)
        .kiteBackground("card", KiteSurface(
            night, radius: 20, shadowColor: .black.opacity(0.25), shadowRadius: 16, shadowY: 8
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
            .kiteID("close", timing: KiteTiming(from: 0.4))
            .padding(.leading, -12)
            Spacer(minLength: 12)
            Cover(track: current)
                .kiteID("cover", surface: KiteSurface(
                    radius: 28, shadowColor: .black.opacity(0.4), shadowRadius: 30, shadowY: 18
                ))
                .aspectRatio(1, contentMode: .fit)
            Spacer(minLength: 24)
            Text(current.title).font(.display(30, .heavy)).kiteID("title", timing: wordTiming)
            Text(current.artist).font(.system(size: 19)).opacity(0.7).kiteID("artist", timing: wordTiming).padding(.top, 4)
            Scrubber(length: current.length)
                .kiteID("scrubber", timing: KiteTiming(from: 0.7))
                .padding(.top, 28)
            HStack {
                skip(-1, "backward.fill").kiteID("back", timing: KiteTiming(from: 0.2))
                Spacer()
                playButton(size: 46).frame(width: 88, height: 88).kiteID("play")
                Spacer()
                skip(1, "forward.fill").kiteID("next", timing: KiteTiming(from: 0.2))
            }
            .padding(.horizontal, 26)
            .padding(.top, 14)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 28)
        .padding(.top, insets.top)
        .padding(.bottom, insets.bottom + 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .kiteBackground("card", KiteSurface(night, radius: 44))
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
                    played = pull($0.location.x, from: 0, to: proxy.size.width)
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
    let colors: [Color]

    static let all = [
        Track(id: 0, title: "Loose Thread", artist: "Paper Harbour", length: "3:42", colors: [.vermilion, .sun, .ink]),
        Track(id: 1, title: "North Wind, Slowly", artist: "Ada Morrow", length: "4:18", colors: [.sea, .sky, .vermilion]),
        Track(id: 2, title: "Rooftop", artist: "The Low Tides", length: "2:57", colors: [.sun, .cloud, .sea]),
        Track(id: 3, title: "Everything Lifts", artist: "Paper Harbour", length: "5:06", colors: [.ink, .sky, .sun]),
        Track(id: 4, title: "Long Way Down", artist: "Milo Verne", length: "3:21", colors: [.sky, .vermilion, .ink]),
    ]
}

/// Cover art drawn from the colours of the track.
private struct Cover: View {
    let track: Track

    var body: some View {
        Canvas { context, size in
            let side = max(size.width, size.height)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(track.colors[0]))
            for ring in 0..<5 {
                let radius = side * (0.92 - Double(ring) * 0.17)
                let center = CGPoint(x: size.width * (0.15 + 0.17 * Double(track.id)), y: size.height)
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(track.colors[(ring + 1) % 3])
                )
            }
        }
    }
}

#Preview { NavigationStack { PlayerDemo() } }
