import KitestringUI
import SwiftUI

struct ChatDemo: View {
    private struct Message: Identifiable, Equatable {
        let id = UUID()
        let text: String
        let isMine: Bool
        var isNew = true
    }

    @State private var messages = [
        Message(text: "Did you check the wind for tomorrow?", isMine: false, isNew: false),
        Message(text: "15 knots after lunch", isMine: true, isNew: false),
    ]
    @State private var draft = ""
    @State private var isTyping = false
    @State private var replies = 0

    private let answers = [
        "Perfect. That's enough to lift the big one. I'll bring the long string and some tape, just in case.",
        "Meet at the north end of the beach? It's emptier there and nobody minds the noise.",
        "Ha, deal. Loser buys noodles.",
    ]

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(messages) { bubble($0) }
                    TypingDots(.standard.with(\.color, .ink).with(\.size, 9))
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        .background(.white, in: Capsule())
                        .kite(isShown: isTyping, appear: .unfurl, dismiss: .fade)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(16)
            }
            .onChange(of: messages) { withAnimation { reader.scrollTo("end") } }
            .onChange(of: isTyping) { withAnimation { reader.scrollTo("end") } }
        }
        .background(Color.sky)
        .safeAreaInset(edge: .bottom) { composer }
        .task {
            guard Rehearsal.name == "chat" else { return }
            await Rehearsal.run([("send", { send() })], rounds: 1, pause: 6)
        }
        .navigationTitle("Hana")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text("Hana").font(.headline)
                    Text(isTyping ? "typing" : "online").font(.caption).shimmer(isTyping)
                }
                .foregroundStyle(Color.ink)
            }
        }
    }

    private func bubble(_ message: Message) -> some View {
        Group {
            if message.isMine || !message.isNew {
                Text(message.text)
            } else {
                TypewriterText(message.text)
            }
        }
        .foregroundStyle(message.isMine ? Color.white : .ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(message.isMine ? Color.sea : .white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .kite(appear: message.isNew ? (message.isMine ? .sent : .unfurl) : .fade)
        .frame(maxWidth: 290, alignment: message.isMine ? .trailing : .leading)
        .frame(maxWidth: .infinity, alignment: message.isMine ? .trailing : .leading)
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("Message", text: $draft)
                .padding(.horizontal, 18)
                .frame(height: 46)
                .background(Color.cloud, in: Capsule())
                .onSubmit(send)
            Button(action: send) {
                Image(systemName: "arrow.up").font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white).frame(width: 46, height: 46)
                    .background(Color.vermilion, in: Circle())
            }
            .buttonStyle(SoftPress())
            .accessibilityLabel("Send")
        }
        .padding(12)
        .background(.white, ignoresSafeAreaEdges: .bottom)
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        messages.append(Message(text: text.isEmpty ? "Then we fly at two" : text, isMine: true))
        draft = ""
        Haptic.light.play()
        guard !isTyping else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.6))
            isTyping = true
            try? await Task.sleep(for: .seconds(2.2))
            isTyping = false
            messages.append(Message(text: answers[replies % answers.count], isMine: false))
            replies += 1
        }
    }
}

private extension Kite {
    /// Your own preset is one line.
    static let sent = Kite.rise.with(\.offsetY, 46).with(\.scale, 0.9).pace(.gust)
}

#Preview { NavigationStack { ChatDemo() } }
