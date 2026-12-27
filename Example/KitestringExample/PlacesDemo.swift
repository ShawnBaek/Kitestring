import KitestringUI
import MapKit
import SwiftUI

/// The ready-made components with view controllers only: a floating sheet over a map, inside a drawer.
struct PlacesDemo: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen { dismiss() }.ignoresSafeArea().toolbar(.hidden, for: .navigationBar)
    }

    private struct Screen: UIViewControllerRepresentable {
        let close: () -> Void

        func makeUIViewController(context: Context) -> UIViewController { PlacesDemo.screen(close: close) }
        func updateUIViewController(_ controller: UIViewController, context: Context) {}
    }

    @MainActor private static func screen(close: @escaping () -> Void) -> UIViewController {
        let looks = LooksViewController()
        let drawer = KiteDrawerController(
            menu: looks, page: Look.all[0].makePage(), style: .standard.with(\.background, Color.mist).with(\.width, 290)
        )
        drawer.haptics = true
        looks.close = close

        if Rehearsal.name == "places" {
            Task {
                await Rehearsal.run([
                    ("middle", { (drawer.page as? KiteFloatingSheetController)?.stop = .fraction(0.45) }),
                    ("up", { (drawer.page as? KiteFloatingSheetController)?.stop = .full }),
                    ("down", { (drawer.page as? KiteFloatingSheetController)?.stop = .height(76) }),
                    ("menu", { drawer.isOpen = true }),
                    ("dark", { looks.choose(1) }),
                    ("middle", { (drawer.page as? KiteFloatingSheetController)?.stop = .fraction(0.45) }),
                    ("menu", { drawer.isOpen = true }),
                    ("two heights", { looks.choose(2) }),
                    ("raise", { (drawer.page as? KiteSheetController)?.isRaised = true }),
                ], rounds: 1, pause: 1)
            }
        }
        return drawer
    }
}

/// One component, dressed in different ways.
private struct Look {
    let name, detail: String
    let makePage: @MainActor () -> UIViewController

    static let all = [
        Look(name: "Standard", detail: "A floating sheet as it comes") {
            KiteFloatingSheetController(behind: MapViewController(), sheet: PlacesViewController())
        },
        Look(name: "Night", detail: "Your own colors, corners and handle") {
            let sheet = KiteFloatingSheetController(
                behind: MapViewController(), sheet: PlacesViewController(),
                style: .standard
                    .with(\.margin, 0).with(\.radius, 18)
                    .with(\.background, Color.graphite).with(\.raisedBackground, Color.graphite)
                    .with(\.handle, KiteHandle(Color.vermilion, size: CGSize(width: 56, height: 4), top: 8))
            )
            sheet.overrideUserInterfaceStyle = .dark
            return sheet
        },
        Look(name: "Two heights", detail: "KiteSheetController") {
            KiteSheetController(
                behind: MapViewController(), sheet: PlacesViewController(), top: 60, peek: 90,
                style: .standard.with(\.handle, .standard)
            )
        },
    ]
}

private final class LooksViewController: UITableViewController {
    var close: () -> Void = {}

    init() { super.init(style: .insetGrouped) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.backgroundColor = .clear
    }

    func choose(_ index: Int) {
        kiteDrawer?.page = Look.all[index].makePage()
        kiteDrawer?.isOpen = false
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 2 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? Look.all.count : 1 }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { section == 0 ? "Looks" : nil }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        var content = UIListContentConfiguration.subtitleCell()
        content.text = indexPath.section == 0 ? Look.all[indexPath.row].name : "All demos"
        content.secondaryText = indexPath.section == 0 ? Look.all[indexPath.row].detail : nil
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        indexPath.section == 0 ? choose(indexPath.row) : close()
    }
}

private final class MapViewController: UIViewController {
    override func loadView() {
        let map = MKMapView()
        map.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 33.4625, longitude: 126.3110),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
        view = map
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        var look = UIButton.Configuration.filled()
        look.image = UIImage(systemName: "line.3.horizontal")
        look.cornerStyle = .capsule
        look.baseBackgroundColor = .systemBackground
        look.baseForegroundColor = .label
        let button = UIButton(configuration: look, primaryAction: UIAction { [weak self] _ in self?.kiteDrawer?.isOpen = true })
        button.accessibilityLabel = "Menu"
        button.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(button)
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            button.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            button.widthAnchor.constraint(equalToConstant: 44),
            button.heightAnchor.constraint(equalToConstant: 44),
        ])
    }
}

private final class PlacesViewController: UITableViewController {
    private let places = [
        ("Aewol Beach", "stay-2"), ("Handam Trail", "trip-0"), ("Windmill Coast", "trip-1"), ("Pine House", "stay-3"),
        ("Pool House", "stay-1"), ("Lantern Road", "stay-5"), ("Long Field", "trip-2"), ("Lake Cabin", "stay-0"),
        ("Tower Hill", "stay-4"), ("Foggy Wood", "cover-1"),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.backgroundColor = .clear
        let title = UILabel(frame: CGRect(x: 0, y: 0, width: 0, height: 64))
        title.text = "   Places nearby"
        title.font = .preferredFont(forTextStyle: .title2).withTraits(.traitBold)
        tableView.tableHeaderView = title
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { places.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        var content = cell.defaultContentConfiguration()
        content.text = places[indexPath.row].0
        content.image = Photo.image(places[indexPath.row].1)
        content.imageProperties.maximumSize = CGSize(width: 48, height: 48)
        content.imageProperties.cornerRadius = 12
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        return cell
    }
}

private extension UIFont {
    func withTraits(_ traits: UIFontDescriptor.SymbolicTraits) -> UIFont {
        fontDescriptor.withSymbolicTraits(traits).map { UIFont(descriptor: $0, size: 0) } ?? self
    }
}
