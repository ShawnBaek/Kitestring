import Kitestring
import SwiftUI

extension View {
    /// Every line of Kitestring in the standard screens sits inside one of these, so that
    /// the screen can be compared with and without it.
    @ViewBuilder func added(_ on: Bool, @ViewBuilder _ lines: (Self) -> some View) -> some View {
        if on { lines(self) } else { self }
    }
}

/// Shows what Kitestring adds to a screen, and turns it off to compare.
struct AddedSheet: View {
    @AppStorage("isLifted") private var on = true
    @Environment(\.dismiss) private var dismiss
    let lines: [(what: String, code: String)]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Kitestring", isOn: $on)
                } footer: {
                    Text("Turn it off to see the same screen without it.")
                }
                Section("Added to this screen") {
                    ForEach(lines, id: \.what) { line in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(line.what)
                            Text(line.code).font(.footnote.monospaced()).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle("What is added")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

/// The button that opens it, for any toolbar.
struct AddedButton: View {
    let lines: [(what: String, code: String)]
    @State private var isOpen = false

    var body: some View {
        Button("What is added", systemImage: "wind") { isOpen = true }
            .sheet(isPresented: $isOpen) { AddedSheet(lines: lines) }
    }
}
