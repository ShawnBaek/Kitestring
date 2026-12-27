import Kitestring
import SwiftUI

@main
struct ExampleApp: App {
    var body: some Scene {
        WindowGroup {
            Group {
                switch Rehearsal.name {
                case "stays": StaysDemo()
                case "posters": PinsDemo()
                case "player": PlayerDemo()
                case "clubs": DrawerDemo()
                case "island": MapDemo()
                case "nearby", "search": NearbyDemo()
                case "listing": NavigationStack { ListingDemo() }
                case "basket": NavigationStack { BasketDemo() }
                case "parcels": NavigationStack { ParcelsDemo() }
                case "trip": NavigationStack { TripDemo() }
                case "chat": NavigationStack { ChatDemo() }
                case "first": FirstLineDemo()
                case "places": PlacesDemo()
                case "split": NavigationStack { SplitDemo() }
                case "gallery": NavigationStack { GalleryDemo() }
                default: HomeView()
                }
            }
            .onAppear { FrameMeter.shared.startIfAsked() }
            .task { await Photo.prepare() }
        }
    }
}

extension Color {
    static let sky = Color(red: 0.74, green: 0.88, blue: 0.96)
    static let cloud = Color(red: 0.95, green: 0.98, blue: 1)
    static let ink = Color(red: 0.06, green: 0.14, blue: 0.25)
    /// The black of the logo.
    static let graphite = Color(red: 0.08, green: 0.09, blue: 0.11)
    /// A quiet grey behind white cards.
    static let mist = Color(red: 0.95, green: 0.95, blue: 0.96)
    static let vermilion = Color(red: 0.94, green: 0.27, blue: 0.18)
    static let sun = Color(red: 1, green: 0.77, blue: 0.19)
    static let sea = Color(red: 0.10, green: 0.42, blue: 0.62)
}

extension Font {
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight).width(.expanded)
    }
}

/// A press that gives a little, used by every button in the app.
struct SoftPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.breeze, value: configuration.isPressed)
    }
}

/// Part of the page itself. Hiding the navigation bar during a transition would change the
/// safe area, and the page behind would jump.
struct BackButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color.ink)
                .frame(width: 44, height: 44).background(.white, in: Circle())
        }
        .accessibilityLabel("Back")
    }
}
