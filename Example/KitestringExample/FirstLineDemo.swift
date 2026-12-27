import Kitestring
import SwiftUI

/// The first example of the README, next to the same screen without Kitestring.
/// Only for its recording: `-Rehearse first`.
struct FirstLineDemo: View {
    @State private var showsMessage = false

    var body: some View {
        HStack(spacing: 12) {
            screen("Without") {
                if showsMessage { message }
            }
            screen("With Kitestring") {
                message.show(when: showsMessage, .rise)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.mist.ignoresSafeArea())
        .task {
            await Rehearsal.run([("show", { showsMessage = true }), ("hide", { showsMessage = false })], rounds: 2, pause: 1.4)
        }
    }

    private var message: some View {
        Text("It arrives today\nat 14:20").font(.subheadline.weight(.medium))
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(Color.graphite, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func screen(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 0) {
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(.secondary).padding(.top, 16)
            Spacer()
            Button("Where is my order?") { showsMessage.toggle() }
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.vermilion)
            // Keeps its height, so that only the message moves.
            ZStack { content() }.frame(height: 92)
            Spacer()
        }
        .frame(maxWidth: .infinity).frame(height: 230)
        .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
