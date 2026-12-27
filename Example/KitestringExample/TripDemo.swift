import Kitestring
import SwiftUI

struct TripDemo: View {
    @State private var scrollY: CGFloat = 0
    @Environment(\.dismiss) private var dismiss

    private let tall: CGFloat = 440

    var body: some View {
        GeometryReader { proxy in
            let short = proxy.safeAreaInsets.top + 60
            // Two numbers are all this header needs.
            let fold = pull(scrollY, from: 0, to: tall - short)
            let late = pull(scrollY, from: 200, to: tall - short, curve: .easeInOut)
            let height = max(tall - scrollY, short)

            ZStack(alignment: .top) {
                ScrollView {
                    days.padding(.top, tall - proxy.safeAreaInsets.top)
                }
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: {
                    scrollY = $1
                }

                Coast(fold: fold)
                    .overlay(Color.sea.opacity(late))
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Jeju, the slow way").font(.display(30, .heavy)).fixedSize()
                            Text("Four days, one small car").font(.title3)
                                .opacity(1 - pull(scrollY, from: 0, to: 140))
                                .frame(height: 26 * (1 - fold), alignment: .top)
                        }
                        .foregroundStyle(.white)
                        .fixedSize()
                        .scaleEffect(1 - 0.36 * fold, anchor: .bottomLeading)
                        .padding(.leading, 24 + 40 * fold)
                        .padding(.bottom, 26 - 7 * fold)
                    }
                    .frame(height: height)
                    .clipShape(UnevenRoundedRectangle(
                        bottomLeadingRadius: 36 * (1 - fold), bottomTrailingRadius: 36 * (1 - fold), style: .continuous
                    ))
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 19, weight: .bold))
                        .foregroundStyle(late > 0.5 ? Color.white : .ink).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Back")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 12)
                .padding(.top, 8)
            }
            .background(Color.cloud.ignoresSafeArea())
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var days: some View {
        VStack(alignment: .leading, spacing: 34) {
            ForEach(Day.all) { day in
                VStack(alignment: .leading, spacing: 16) {
                    Text(day.title).font(.display(21))
                    ForEach(day.stops, id: \.name) { stop in
                        HStack(alignment: .top, spacing: 16) {
                            Text(stop.time).font(.subheadline.monospacedDigit())
                                .foregroundStyle(Color.ink.opacity(0.65)).frame(width: 48, alignment: .leading)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(stop.name).font(.headline)
                                Text(stop.note).font(.subheadline).foregroundStyle(Color.ink.opacity(0.65))
                            }
                        }
                    }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
        .padding(.top, 8)
    }
}

/// Layers that drift apart as the header folds.
private struct Coast: View {
    let fold: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let (w, h) = (proxy.size.width, max(proxy.size.height, 1))
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [.sky, .cloud, .sun], startPoint: .top, endPoint: .bottom)
                Circle().fill(Color.vermilion).frame(width: 96, height: 96)
                    .position(x: w * 0.74, y: h * 0.36 + fold * 160)
                hill(w, h, base: 0.56, rise: 0.20, peak: 0.36).fill(Color.sea.opacity(0.55)).offset(y: fold * 70)
                hill(w, h, base: 0.68, rise: 0.12, peak: 0.80).fill(Color.sea).offset(y: fold * 35)
                hill(w, h, base: 0.80, rise: 0.08, peak: 0.20).fill(Color.ink)
            }
        }
    }

    private func hill(_ w: CGFloat, _ h: CGFloat, base: CGFloat, rise: CGFloat, peak: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: h * base))
            path.addCurve(
                to: CGPoint(x: w * peak, y: h * (base - rise)),
                control1: CGPoint(x: w * peak * 0.4, y: h * base),
                control2: CGPoint(x: w * peak * 0.6, y: h * (base - rise))
            )
            path.addCurve(
                to: CGPoint(x: w, y: h * base),
                control1: CGPoint(x: w * (peak + (1 - peak) * 0.4), y: h * (base - rise)),
                control2: CGPoint(x: w * (peak + (1 - peak) * 0.6), y: h * base)
            )
            path.addLine(to: CGPoint(x: w, y: h + 100))
            path.addLine(to: CGPoint(x: 0, y: h + 100))
            path.closeSubpath()
        }
    }
}

private struct Day: Identifiable {
    let id: Int
    let title: String
    let stops: [(time: String, name: String, note: String)]

    static let all = [
        Day(id: 1, title: "Thursday", stops: [
            ("11:20", "Pick up the car", "Airport lot, east exit"),
            ("13:00", "Noodles in Aewol", "Pork broth, get there before one"),
            ("17:40", "Hyeopjae beach", "Low tide, bring sandals"),
        ]),
        Day(id: 2, title: "Friday", stops: [
            ("06:10", "Seongsan sunrise", "Thirty minutes of stairs"),
            ("10:30", "Ferry to Udo", "Rent the electric bikes"),
            ("15:00", "Peanut ice cream", "The blue shop, not the yellow one"),
        ]),
        Day(id: 3, title: "Saturday", stops: [
            ("08:00", "Hallasan, Yeongsil trail", "Two hours up, layers needed"),
            ("14:30", "Bathhouse", "Towels included"),
            ("19:00", "Black pork, table for two", "Ask for the window"),
        ]),
        Day(id: 4, title: "Sunday", stops: [
            ("09:30", "Tangerine farm", "Pick your own, two kilos each"),
            ("12:00", "Drop off the car", "Fill the tank first"),
        ]),
    ]
}

#Preview { TripDemo() }
