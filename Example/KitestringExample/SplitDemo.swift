import KitestringUI
import SwiftUI

struct SplitDemo: View {
    @State private var people = 3
    @State private var tip = 10
    @State private var isPaid = false

    private let bill = 128.40
    private var share: Double { bill * (1 + Double(tip) / 100) / Double(people) }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Noodles at Aewol").font(.title3)
                RollingNumber(share, format: .currency(code: "USD").presentation(.narrow))
                    .font(.display(58, .heavy))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(.top, 6)
                Text("each, from \(bill, format: .currency(code: "USD").presentation(.narrow))").opacity(0.7)
                Spacer()
                Text("People").font(.headline)
                HStack {
                    step("minus", -1)
                    Spacer()
                    RollingNumber(people).font(.display(44))
                    Spacer()
                    step("plus", 1)
                }
                .padding(.vertical, 12)
                Text("Tip").font(.headline).padding(.top, 20)
                HStack(spacing: 8) {
                    ForEach([0, 10, 15, 20], id: \.self) { value in
                        Button { tip = value; Haptic.light.play() } label: {
                            Text("\(value)%").font(.system(size: 17, weight: .semibold))
                                .frame(maxWidth: .infinity).frame(height: 50)
                                .foregroundStyle(tip == value ? Color.sun : .ink)
                                .background(tip == value ? Color.ink : .ink.opacity(0.1), in: Capsule())
                        }
                        .buttonStyle(SoftPress())
                    }
                }
                .padding(.top, 12)
                Button { isPaid = true } label: {
                    Text("Send requests").font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 60)
                        .background(Color.vermilion, in: Capsule())
                }
                .buttonStyle(SoftPress())
                .padding(.top, 34)
            }
            .foregroundStyle(Color.ink)
            .padding(24)

            receipt
                .kite(
                    isShown: $isPaid,
                    appear: .rise.with(\.offsetY, 340).with(\.opacity, 1).pace(.gust).with(\.haptic, .success),
                    dismiss: .reelIn.with(\.offsetY, 340).with(\.opacity, 1),
                    drag: .down,
                    haptics: true
                )
                .padding(12)
        }
        .background(Color.sun.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard Rehearsal.name == "split" else { return }
            await Rehearsal.run([
                ("four", { people = 4 }), ("tip", { tip = 20 }), ("send", { isPaid = true }), ("away", { isPaid = false }),
                ("tip back", { tip = 10 }), ("three", { people = 3 }),
            ], rounds: 1, pause: 1)
        }
    }

    private var receipt: some View {
        VStack(alignment: .leading, spacing: 18) {
            Capsule().fill(.white.opacity(0.3)).frame(width: 40, height: 5).frame(maxWidth: .infinity)
            Text("Requests sent").font(.display(25))
            ForEach(["Hana", "Theo", "Inés", "Sam", "Priya", "Jun", "Oleg"].prefix(min(people - 1, 4)), id: \.self) { name in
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
        .background(Color.ink, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    private func step(_ icon: String, _ change: Int) -> some View {
        Button {
            people = min(max(people + change, 2), 8)
            Haptic.light.play()
        } label: {
            Image(systemName: icon).font(.system(size: 20, weight: .bold)).frame(width: 60, height: 60)
                .background(Color.ink.opacity(0.1), in: Circle())
        }
        .buttonStyle(SoftPress())
        .accessibilityLabel(change > 0 ? "More people" : "Fewer people")
    }
}

#Preview { NavigationStack { SplitDemo() } }
