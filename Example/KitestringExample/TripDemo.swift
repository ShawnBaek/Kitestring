import Kitestring
import SwiftUI

/// A booking in a plain `List`. Cancelling it asks first, in an alert of our own.
struct TripDemo: View {
    @AppStorage("isLifted") private var on = true
    @State private var isAsking = false
    @State private var isCancelled = false

    var body: some View {
        List {
            Section {
                Photo("stay-0").frame(height: 220).listRowInsets(EdgeInsets())
                VStack(alignment: .leading, spacing: 4) {
                    Text("Boathouse on the lake").font(.title2.bold())
                    Text(isCancelled ? "Cancelled" : "Friday to Sunday, 2 guests").foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }
            Section("Your booking") {
                LabeledContent("Arrive", value: "Friday, from 15:00")
                LabeledContent("Leave", value: "Sunday, before 11:00")
                LabeledContent("Paid", value: "€ 384")
            }
            Section {
                Button("Cancel this trip", role: .destructive) { isAsking = true }.disabled(isCancelled)
            }
        }
        .navigationTitle("Trip")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { AddedButton(lines: Self.lines) }
        // Kitestring: our own alert, with the motion of the system's.
        .customAlert(isPresented: asking(on)) {
            CancelAlert { isAsking = false } cancel: { (isAsking, isCancelled) = (false, true) }
        }
        // Without it: the system's alert.
        .alert("Cancel this trip?", isPresented: asking(!on)) {
            Button("Keep it", role: .cancel) {}
            Button("Cancel trip", role: .destructive) { isCancelled = true }
        } message: {
            Text("You get € 384 back within three days.")
        }
        .task {
            guard Rehearsal.name == "trip" else { return }
            await Rehearsal.run([("ask", { isAsking = true }), ("keep", { isAsking = false })], pause: 1.4)
        }
    }

    private func asking(_ applies: Bool) -> Binding<Bool> {
        Binding(get: { isAsking && applies }, set: { if applies { isAsking = $0 } })
    }

    private static let lines = [
        ("Your own alert, moving like Apple's", ".customAlert(isPresented: $isAsking) {\n    CancelAlert()\n}"),
        ("The same in UIKit", "presentAlert(myAlert)"),
    ]
}

/// Any view will do. Its colour and corners are its own.
private struct CancelAlert: View {
    let keep: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Photo("stay-0")
                .frame(width: 92, height: 92)
                .clipShape(Circle())
                .padding(.top, 26)
            VStack(spacing: 6) {
                Text("Cancel this trip?").font(.title3.bold())
                Text("You get € 384 back within three days.").font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.top, 16)
            HStack(spacing: 10) {
                button("Keep it", .primary, Color(.secondarySystemFill), action: keep)
                button("Cancel trip", .white, .vermilion, action: cancel)
            }
            .padding(16)
            .padding(.top, 4)
        }
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 38, style: .continuous))
    }

    private func button(_ title: String, _ text: Color, _ fill: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.headline).foregroundStyle(text)
                .frame(maxWidth: .infinity, minHeight: 50).background(fill, in: Capsule())
        }
        .buttonStyle(SoftPress())
    }
}
