import Kitestring
import SwiftUI
import UIKit

/// UIKit: a table view controller as Xcode's template makes it, with a few lines of Kitestring.
final class ParcelsViewController: UITableViewController {
    private struct Parcel: Hashable {
        let name, place: String
        var isHere = false
    }

    private var parcels = [
        Parcel(name: "Delta kite", place: "At the corner shop"), Parcel(name: "Silk tail", place: "With the neighbours"),
        Parcel(name: "Line, 50 m", place: "In the parcel room"), Parcel(name: "Spare spars", place: "Out for delivery"),
        Parcel(name: "Winder", place: "Left Rotterdam"), Parcel(name: "Repair tape", place: "Packed"),
        Parcel(name: "Wind meter", place: "Packed"), Parcel(name: "Ground stake", place: "Packed"),
        Parcel(name: "Carry bag", place: "Ordered"), Parcel(name: "Gloves", place: "Ordered"),
        Parcel(name: "Box kite", place: "Ordered"), Parcel(name: "Spare line", place: "Ordered"),
    ]
    private let picture = UIImageView(image: UIImage(
        systemName: "shippingbox.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 84)
    ))
    private let countLabel = UILabel()
    private let banner = UILabel()
    private var on: Bool { UserDefaults.standard.object(forKey: "isLifted") == nil || UserDefaults.standard.bool(forKey: "isLifted") }

    init() { super.init(style: .insetGrouped) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "parcel")
        makeHeader()
        makeBanner()

        // Kitestring: the header follows the finger.
        tableView.kiteScroll(from: 0, to: 150) { [weak self] progress in
            guard let self, on else { return }
            picture.alpha = 1 - progress
            picture.transform = CGAffineTransform(translationX: 0, y: 70 * progress).scaledBy(x: 1 - 0.4 * progress, y: 1 - 0.4 * progress)
            countLabel.alpha = 1 - pull(progress, from: 0, to: 0.6)
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { parcels.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "parcel", for: indexPath)
        configure(cell, parcels[indexPath.row])
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let parcel = parcels[indexPath.row]
        let popup = ParcelViewController(name: parcel.name, place: parcel.place, isHere: parcel.isHere) { [weak self] in
            self?.toggle(indexPath)
        }
        if on {
            // Kitestring: a popup that can be dragged away.
            present(popup, kite: .rise, drag: .down, haptics: true)
        } else {
            popup.sheetPresentationController?.detents = [.medium()]
            present(popup, animated: true)
        }
    }

    private func toggle(_ indexPath: IndexPath) {
        parcels[indexPath.row].isHere.toggle()
        let parcel = parcels[indexPath.row]
        if let cell = tableView.cellForRow(at: indexPath) {
            configure(cell, parcel)
            // Kitestring: the tick grows into place.
            if on, parcel.isHere { cell.accessoryView?.kite(appear: .unfurl.with(\.scale, 0.3).pace(.swoop)) }
        }
        updateCount()
        banner.text = "\(parcel.name) is here"
        show(parcel.isHere)
    }

    private func configure(_ cell: UITableViewCell, _ parcel: Parcel) {
        var content = cell.defaultContentConfiguration()
        content.text = parcel.name
        content.secondaryText = parcel.isHere ? "Received" : parcel.place
        content.secondaryTextProperties.color = .secondaryLabel
        content.image = UIImage(systemName: "shippingbox")
        content.imageProperties.tintColor = UIColor(.sea)
        cell.contentConfiguration = content
        let tick = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))
        tick.tintColor = UIColor(.vermilion)
        tick.contentMode = .scaleAspectFit
        tick.frame = CGRect(x: 0, y: 0, width: 26, height: 26)
        cell.accessoryView = parcel.isHere ? tick : nil
        cell.accessibilityTraits = parcel.isHere ? [.button, .selected] : .button
    }

    private func show(_ isShown: Bool) {
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(hideBanner), object: nil)
        if on {
            // Kitestring: a banner that can be pushed away.
            banner.kite(
                isShown: isShown, appear: .rise.with(\.offsetY, 90).pace(.gust), dismiss: .reelIn.with(\.offsetY, 90),
                drag: .down, haptics: true
            )
        } else {
            banner.isHidden = !isShown
        }
        if isShown { perform(#selector(hideBanner), with: nil, afterDelay: 2.5) }
    }

    @objc private func hideBanner() { show(false) }

    private func updateCount() {
        let left = parcels.filter { !$0.isHere }.count
        countLabel.text = left == 0 ? "Everything is here" : "\(left) on the way"
    }

    private func makeHeader() {
        picture.tintColor = UIColor(.sun)
        picture.contentMode = .scaleAspectFit
        countLabel.font = .preferredFont(forTextStyle: .title2)
        countLabel.adjustsFontForContentSizeCategory = true
        updateCount()
        let stack = UIStackView(arrangedSubviews: [picture, countLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.frame = CGRect(x: 0, y: 0, width: 0, height: 170)
        picture.heightAnchor.constraint(equalToConstant: 110).isActive = true
        tableView.tableHeaderView = stack
    }

    private func makeBanner() {
        banner.font = .preferredFont(forTextStyle: .headline)
        banner.adjustsFontForContentSizeCategory = true
        banner.textColor = .white
        banner.textAlignment = .center
        banner.backgroundColor = UIColor(.ink)
        banner.layer.cornerRadius = 25
        banner.layer.masksToBounds = true
        banner.isUserInteractionEnabled = true
        banner.isHidden = true
        banner.translatesAutoresizingMaskIntoConstraints = false
        tableView.addSubview(banner)
        // The frame guide, so it stays in place while the table scrolls.
        NSLayoutConstraint.activate([
            banner.centerXAnchor.constraint(equalTo: tableView.frameLayoutGuide.centerXAnchor),
            banner.bottomAnchor.constraint(equalTo: tableView.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            banner.heightAnchor.constraint(greaterThanOrEqualToConstant: 50),
            banner.widthAnchor.constraint(equalToConstant: 280),
        ])
    }

    static let lines = [
        ("A popup that can be dragged away", "present(popup, kite: .rise, drag: .down)"),
        ("The header follows the finger", "tableView.kiteScroll(from: 0, to: 150) { … }"),
        ("The tick grows into place", "tick.kite(appear: .unfurl)"),
        ("A banner that can be pushed away", "banner.kite(drag: .down, haptics: true)"),
    ]
}

/// A plain view controller. It closes itself with `dismiss(animated:)`, as any other.
private final class ParcelViewController: UIViewController {
    private let name, place: String
    private let isHere: Bool
    private let onToggle: () -> Void

    init(name: String, place: String, isHere: Bool, onToggle: @escaping () -> Void) {
        (self.name, self.place, self.isHere, self.onToggle) = (name, place, isHere, onToggle)
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = CGSize(width: 320, height: 0)
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        view.layer.cornerRadius = 32
        view.layer.cornerCurve = .continuous

        let picture = UIImageView(image: UIImage(
            systemName: "shippingbox.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 64)
        ))
        picture.tintColor = UIColor(.sun)
        let title = label(name, .title2)
        let detail = label(isHere ? "Received" : place, .body)
        detail.textColor = .secondaryLabel

        var configuration = UIButton.Configuration.borderedProminent()
        configuration.title = isHere ? "Not here yet" : "I have it"
        configuration.buttonSize = .large
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = UIColor(.sea)
        let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            dismiss(animated: true, completion: onToggle)
        })

        let stack = UIStackView(arrangedSubviews: [picture, title, detail, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.setCustomSpacing(20, after: picture)
        stack.setCustomSpacing(28, after: detail)
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        let bottom = stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 32),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            bottom,
            button.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
    }

    private func label(_ text: String, _ style: UIFont.TextStyle) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }
}

/// The bridge from the SwiftUI list of samples.
struct ParcelsDemo: View {
    var body: some View {
        Controller()
            .ignoresSafeArea()
            .navigationTitle("Parcels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { AddedButton(lines: ParcelsViewController.lines) }
    }

    private struct Controller: UIViewControllerRepresentable {
        func makeUIViewController(context: Context) -> ParcelsViewController { ParcelsViewController() }
        func updateUIViewController(_ controller: ParcelsViewController, context: Context) {}
    }
}
