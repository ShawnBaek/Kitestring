import Kitestring
import SwiftUI

/// A picture leaves the grid, fills the screen, and goes back to its own gap.
struct PinsDemo: View {
    @State private var selected: Pin?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                BackButton().shadow(color: .ink.opacity(0.14), radius: 8, y: 2)
                Text("Posters").font(.display(30, .heavy))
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
        .kiteZoom(item: $selected, preparing: Rehearsal.isCold ? nil : Pin.all.first, backdrop: .cleared, haptics: true) { pin in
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
                    Poster(pin: pin).aspectRatio(pin.ratio, contentMode: .fit).kiteSource(pin.id, radius: 18)
                }
                .buttonStyle(SoftPress())
                .accessibilityLabel(pin.words.replacingOccurrences(of: "\n", with: " "))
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
                Poster(pin: pin).aspectRatio(pin.ratio, contentMode: .fit)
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
                        Button { withAnimation(.kite(.breeze)) { isSaved.toggle() }; Haptic.success.play() } label: {
                            Text(isSaved ? "Saved" : "Save").font(.headline)
                                .foregroundStyle(.white).padding(.horizontal, 24).frame(height: 48)
                                .background(isSaved ? Color.ink : .vermilion, in: Capsule())
                        }
                    }
                    .buttonStyle(SoftPress())
                    Text(pin.title).font(.display(21))
                    Text("Three colours, one idea. Printed on heavy paper and pinned above the desk.")
                        .foregroundStyle(Color.ink.opacity(0.65))
                }
                .padding(20)
                .kiteFollows(.rise, timing: KiteTiming(from: 0.5))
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
            .kiteFollows(.fade, timing: KiteTiming(from: 0.6))
            .padding(.trailing, 16)
            .padding(.top, 6)
        }
    }
}

struct Pin: Identifiable {
    let id: Int
    let title, words: String
    let ratio: CGFloat
    let colors: [Color]

    static let all = [
        Pin(id: 0, title: "Hold on loosely", words: "Hold\non\nloosely", ratio: 0.66, colors: [.vermilion, .sun, .cloud]),
        Pin(id: 1, title: "Good wind", words: "Good\nwind", ratio: 0.95, colors: [.sky, .sea, .ink]),
        Pin(id: 2, title: "Look up", words: "Look\nup", ratio: 0.9, colors: [.sun, .ink, .ink]),
        Pin(id: 3, title: "No strings", words: "No\nstrings", ratio: 0.62, colors: [.ink, .vermilion, .sun]),
        Pin(id: 4, title: "Sunday sky", words: "Sunday\nsky", ratio: 0.72, colors: [.sea, .sky, .cloud]),
        Pin(id: 5, title: "Stay out late", words: "Stay\nout\nlate", ratio: 0.8, colors: [.cloud, .vermilion, .ink]),
    ]
}

private struct Poster: View {
    let pin: Pin

    var body: some View {
        Canvas { context, size in
            let (w, h) = (size.width, size.height)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pin.colors[0]))
            let accent = GraphicsContext.Shading.color(pin.colors[1])
            switch pin.id % 3 {
            case 0:
                for ring in 0..<4 {
                    let r = w * (0.52 - Double(ring) * 0.12)
                    context.stroke(
                        Path(ellipseIn: CGRect(x: w * 0.62 - r, y: h * 0.80 - r, width: r * 2, height: r * 2)),
                        with: accent, lineWidth: w * 0.06
                    )
                }
            case 1:
                for line in 0..<6 {
                    var path = Path()
                    let y = h * (0.62 + Double(line) * 0.07)
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addCurve(to: CGPoint(x: w, y: y - h * 0.05),
                                  control1: CGPoint(x: w * 0.35, y: y - h * 0.16), control2: CGPoint(x: w * 0.6, y: y + h * 0.12))
                    context.stroke(path, with: accent, lineWidth: w * 0.035)
                }
            default:
                context.fill(Path { path in
                    path.addLines([CGPoint(x: w * 0.60, y: h * 0.58), CGPoint(x: w * 0.88, y: h * 0.72),
                                   CGPoint(x: w * 0.60, y: h * 0.96), CGPoint(x: w * 0.32, y: h * 0.72)])
                    path.closeSubpath()
                }, with: accent)
            }
            context.draw(
                Text(pin.words).font(.display(w * 0.15, .black)).foregroundStyle(pin.colors[2]),
                at: CGPoint(x: w * 0.08, y: w * 0.14), anchor: .topLeading
            )
        }
    }
}
