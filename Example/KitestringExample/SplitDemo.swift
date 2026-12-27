import KitestringUI
import SwiftUI

struct SplitDemo: View {
    @State private var people = 3
    @State private var tip = 10
    @State private var isPaid = false
    @Namespace private var tips

    private let bill = 128.40
    private let names = ["You", "Hana", "Theo", "Inés", "Sam", "Priya", "Jun", "Oleg"]
    private var share: Double { bill * (1 + Double(tip) / 100) / Double(people) }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Noodles at Aewol").font(.headline)
                RollingNumber(share, format: .currency(code: "USD").presentation(.narrow))
                    .font(.system(size: 72, weight: .bold)).tracking(-2)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(.top, 4)
                Text("each, from \(bill, format: .currency(code: "USD").presentation(.narrow))").foregroundStyle(.secondary)
                table.padding(.top, 28)
                Spacer()
                HStack {
                    Text("People").font(.headline)
                    Spacer()
                    HStack(spacing: 0) {
                        step("minus", -1)
                        RollingNumber(people).font(.title2.bold()).frame(width: 36)
                        step("plus", 1)
                    }
                    .background(Color.mist, in: Capsule())
                }
                HStack(spacing: 0) {
                    Text("Tip").font(.headline)
                    Spacer()
                    HStack(spacing: 0) {
                        ForEach([0, 10, 15, 20], id: \.self) { value in
                            Button { tip = value; Haptic.light.play() } label: {
                                Text("\(value)%").font(.subheadline.weight(.semibold))
                                    .frame(width: 58, height: 44)
                                    .foregroundStyle(tip == value ? Color.white : .graphite)
                                    .background { if tip == value { Capsule().fill(Color.graphite).matchedGeometryEffect(id: "tip", in: tips) } }
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(SoftPress())
                        }
                    }
                    .animation(.gust, value: tip)
                    .padding(4)
                    .background(Color.mist, in: Capsule())
                }
                .padding(.top, 16)
                Button { isPaid = true } label: {
                    Text("Send requests").font(.headline)
                        .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 58)
                        .background(Color.vermilion, in: Capsule())
                }
                .buttonStyle(SoftPress())
                .padding(.top, 28)
            }
            .foregroundStyle(Color.graphite)
            .padding(24)

            receipt
                .show(
                    when: $isPaid,
                    .rise.with(\.offsetY, 340).with(\.opacity, 1).pace(.gust).with(\.haptic, .success),
                    hide: .reelIn.with(\.offsetY, 340).with(\.opacity, 1),
                    drag: .down,
                    haptics: true
                )
                .padding(12)
        }
        .background(Color.white.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard Rehearsal.name == "split" else { return }
            await Rehearsal.run([
                ("four", { people = 4 }), ("tip", { tip = 20 }), ("send", { isPaid = true }), ("away", { isPaid = false }),
                ("tip back", { tip = 10 }), ("three", { people = 3 }),
            ], rounds: 1, pause: 1)
        }
    }

    /// Everyone who pays, as overlapping circles.
    private var table: some View {
        HStack(spacing: -8) {
            ForEach(names.prefix(people), id: \.self) { name in
                Text(name.prefix(1)).font(.subheadline.weight(.semibold))
                    .foregroundStyle(name == "You" ? Color.white : .graphite)
                    .frame(width: 44, height: 44)
                    .background(name == "You" ? Color.graphite : .mist, in: Circle())
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .animation(.gust, value: people)
        .accessibilityHidden(true)
    }

    private var receipt: some View {
        VStack(alignment: .leading, spacing: 18) {
            Capsule().fill(.white.opacity(0.3)).frame(width: 40, height: 5).frame(maxWidth: .infinity)
            Text("Requests sent").font(.title2.bold())
            ForEach(names.dropFirst().prefix(min(people - 1, 4)), id: \.self) { name in
                HStack {
                    Text(name)
                    Spacer()
                    Text(share, format: .currency(code: "USD").presentation(.narrow)).monospacedDigit()
                }
            }
            Text("Drag down to put it away").font(.subheadline).opacity(0.7)
        }
        .foregroundStyle(.white)
        .padding(24)
        .padding(.top, -10)
        .background(Color.graphite, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    private func step(_ icon: String, _ change: Int) -> some View {
        Button {
            people = min(max(people + change, 2), 8)
            Haptic.light.play()
        } label: {
            Image(systemName: icon).font(.system(size: 16, weight: .bold)).frame(width: 52, height: 52)
                .contentShape(Circle())
        }
        .buttonStyle(SoftPress())
        .accessibilityLabel(change > 0 ? "More people" : "Fewer people")
    }
}

#Preview { NavigationStack { SplitDemo() } }
