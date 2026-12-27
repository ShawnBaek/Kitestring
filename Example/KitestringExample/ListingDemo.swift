import KitestringUI
import SwiftUI

/// A detail page made of standard parts: a scroll view, a navigation bar and a button.
struct ListingDemo: View {
    @AppStorage("isLifted") private var on = true
    @State private var years = 25
    @State private var isSaved = false
    @State private var isAsking = false

    private let home = Stay.all[4]
    private var monthly: Int { 412_000 / (years * 12) + 640 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Photo(home.photo)
                    .frame(height: 440)
                    .background(alignment: .top) { Color(red: 0.73, green: 0.71, blue: 0.70).frame(height: 600).offset(y: -599) }
                    .added(on) { $0.kiteFollows(.fade.with(\.offsetY, 150), timing: KiteTiming(), reversed: true) }
                facts
                    .padding(.horizontal, 20)
                    .padding(.vertical, 28)
                    .background(Color(.systemBackground))
            }
        }
        .ignoresSafeArea(edges: .top)
        .softTopEdge()
        .background(Color(.systemBackground))
        .safeAreaInset(edge: .bottom) {
            Button { isAsking = true } label: { Text("Book a viewing").font(.headline).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.vermilion)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.bar)
                .added(on) { $0.kiteFollows(.rise.with(\.offsetY, 90), timing: KiteTiming(from: 0.55, to: 0.9)) }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(home.name).font(.headline)
                    .added(on) { $0.kiteFollows(.rise, timing: KiteTiming(from: 0.75)) }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Save", systemImage: isSaved ? "heart.fill" : "heart") {
                    withAnimation(on ? .kite(.swoop) : nil) { isSaved.toggle() }
                    if on { Haptic.light.play() }
                }
                .tint(isSaved ? .vermilion : .ink)
                .scaleEffect(isSaved ? 1.15 : 1)
                AddedButton(lines: Self.lines)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .added(on) { $0.kiteScroll(from: 0, to: 330) }
        .confirmationDialog("When suits you?", isPresented: $isAsking, titleVisibility: .visible) {
            Button("This weekend") {}
            Button("Next week") {}
        }
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text(home.name).font(.largeTitle.bold())
                Text("New launch, ready in spring 2028").foregroundStyle(.secondary)
            }
            GroupBox("Monthly payment") {
                VStack(alignment: .leading, spacing: 12) {
                    Group {
                        if on { RollingNumber(monthly, format: .currency(code: "EUR").precision(.fractionLength(0))) }
                        else { Text(monthly, format: .currency(code: "EUR").precision(.fractionLength(0))).monospacedDigit() }
                    }
                    .font(.largeTitle.bold())
                    Stepper("Over \(years) years", value: $years, in: 5...35, step: 5)
                }
                .padding(.top, 8)
            }
            Text(home.note)
            ForEach(home.reasons, id: \.title) { reason in fact(reason.icon, reason.title, reason.text) }
            Divider()
            Text("The homes").font(.title2.bold())
            fact("bed.double", "One bedroom", "48 m², from €412,000")
            fact("bed.double.fill", "Two bedrooms", "71 m², from €586,000")
            fact("square.split.2x2", "Corner homes", "94 m², two left")
            Divider()
            Text("In the building").font(.title2.bold())
            fact("figure.pool.swim", "Pool on the roof", "Heated, open all year")
            fact("bicycle", "Room for 200 bikes", "With a pump and a workbench")
            fact("shippingbox", "Parcel room", "Opens with your phone")
        }
    }

    private func fact(_ icon: String, _ title: String, _ text: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: icon).foregroundStyle(Color.sea).frame(width: 28)
        }
    }

    private static let lines = [
        ("Scrolling drives the page", ".kiteScroll(from: 0, to: 330)"),
        ("The title rises into the bar", ".kiteFollows(.rise)"),
        ("The picture stays behind", ".kiteFollows(.fade.with(\\.offsetY, 150),\n             reversed: true)"),
        ("The button arrives", ".kiteFollows(.rise)"),
        ("Digits roll", "RollingNumber(monthly, format: …)"),
        ("The heart swings", "withAnimation(.kite(.swoop)) { … }"),
    ]
}

extension View {
    /// The picture reaches the top of the screen, so the bar should not end in a line.
    @ViewBuilder fileprivate func softTopEdge() -> some View {
        if #available(iOS 26, *) { scrollEdgeEffectStyle(.soft, for: .top) } else { self }
    }
}

#Preview { NavigationStack { ListingDemo() } }
