import KitestringUI
import SwiftUI

/// A plain `List` with steppers, a total and a message.
struct BasketDemo: View {
    @AppStorage("isLifted") private var on = true
    @State private var items = Item.all
    @State private var hasOrdered = false
    @State private var isLoading = true

    private var total: Double { items.reduce(0) { $0 + $1.price * Double($1.count) } }
    private let euros = FloatingPointFormatStyle<Double>.Currency(code: "EUR")

    var body: some View {
        List {
            Section {
                ForEach($items) { $item in
                    VStack(alignment: .leading, spacing: 10) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.headline)
                                Text(item.price, format: euros).foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: item.icon).foregroundStyle(item.color)
                        }
                        Stepper(value: $item.count, in: 1...20) {
                            if on { RollingNumber(item.count) } else { Text("\(item.count)").monospacedDigit() }
                        }
                    }
                }
                .onDelete { items.remove(atOffsets: $0) }
            }
            Section("Goes well with it") {
                ForEach(["Silk tail, red, 3 m", "Winder with a brake"], id: \.self) { name in
                    Label(name, systemImage: "plus.circle").redacted(reason: isLoading ? .placeholder : [])
                }
                .added(on) { $0.shimmer(isLoading) }
            }
        }
        .navigationTitle("Basket")
        .toolbar { AddedButton(lines: Self.lines) }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 14) {
                LabeledContent("Total") {
                    if on { RollingNumber(total, format: euros) } else { Text(total, format: euros).monospacedDigit() }
                }
                .font(.title2.bold())
                .foregroundStyle(.primary)
                Button { hasOrdered = true } label: { Text("Order").font(.headline).frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .tint(.sea)
            }
            .padding(20)
            .background(.bar)
        }
        .overlay(alignment: .top) {
            if on {
                message.kite(
                    isShown: $hasOrdered, appear: .rise.with(\.offsetY, -80).pace(.gust).with(\.haptic, .success),
                    dismiss: .reelIn.with(\.offsetY, -80), drag: .up, haptics: true
                )
            } else if hasOrdered {
                message
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            isLoading = false
        }
        .task {
            guard Rehearsal.name == "basket" else { return }
            await Rehearsal.run([
                ("one more", { items[0].count = 2 }), ("two more", { items[1].count = 4 }), ("order", { hasOrdered = true }),
                ("away", { hasOrdered = false }), ("one less", { items[0].count = 1 }), ("two less", { items[1].count = 2 }),
            ], rounds: 1, pause: 1.1)
        }
        .task(id: hasOrdered) {
            guard hasOrdered, (try? await Task.sleep(for: .seconds(3))) != nil else { return }
            hasOrdered = false
        }
    }

    private var message: some View {
        Label("Ordered. It ships today.", systemImage: "checkmark.circle.fill")
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.ink, in: Capsule())
            .padding(.top, 8)
    }

    private static let lines = [
        ("The message drops in, and can be pushed away", ".kite(isShown: $hasOrdered, drag: .up)"),
        ("Digits roll", "RollingNumber(total, format: euros)"),
        ("Light over what is loading", ".shimmer(isLoading)"),
    ]
}

private struct Item: Identifiable {
    let name, icon: String
    let price: Double
    let color: Color
    var count = 1
    var id: String { name }

    static let all = [
        Item(name: "Delta kite, 1.6 m", icon: "wind", price: 48, color: .vermilion),
        Item(name: "Line, 50 m", icon: "circle.dashed", price: 12.5, color: .sea, count: 2),
        Item(name: "Spare spars", icon: "line.diagonal", price: 9, color: .sun, count: 4),
    ]
}

#Preview { NavigationStack { BasketDemo() } }
