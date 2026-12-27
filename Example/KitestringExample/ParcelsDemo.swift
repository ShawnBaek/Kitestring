import Kitestring
import SwiftUI
import UIKit

/// UIKit: a table view controller as Xcode's template makes it, with a few lines of Kitestring.
final class ParcelsViewController: UITableViewController {
    private var parcels = Parcel.all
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
        tableView.register(ParcelCell.self, forCellReuseIdentifier: "parcel")
        makeHeader()
        makeBanner()

        // Kitestring: the header follows the finger.
        tableView.onScrollProgress(from: 0, to: 150) { [weak self] progress in
            guard let self, on else { return }
            picture.alpha = 1 - progress
            picture.transform = CGAffineTransform(translationX: 0, y: 70 * progress).scaledBy(x: 1 - 0.4 * progress, y: 1 - 0.4 * progress)
            countLabel.alpha = 1 - normalized(progress, from: 0, to: 0.6)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard Rehearsal.name == "parcels", presentedViewController == nil else { return }
        Task { [self] in
            await Rehearsal.run([
                ("open", { [self] in tableView(tableView, didSelectRowAt: IndexPath(row: 0, section: 0)) }),
                ("close", { [self] in presentedViewController?.dismiss(animated: true) }),
            ], pause: 1.6)
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { parcels.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "parcel", for: indexPath) as! ParcelCell
        configure(cell, parcels[indexPath.row])
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let parcel = parcels[indexPath.row]
        let card = ParcelViewController(parcel, isLifted: on) { [weak self] in self?.toggle(indexPath) }
        if on {
            // Kitestring: a card above the bottom edge, that can be dragged away.
            present(card, kite: .rise.pace(.settle), dismiss: .reelIn, at: .bottom, drag: .down, haptics: true)
        } else {
            card.sheetPresentationController?.detents = [.custom { _ in 520 }]
            present(card, animated: true)
        }
    }

    private func toggle(_ indexPath: IndexPath) {
        parcels[indexPath.row].isHere.toggle()
        let parcel = parcels[indexPath.row]
        if let cell = tableView.cellForRow(at: indexPath) as? ParcelCell {
            configure(cell, parcel)
            // Kitestring: the tick grows into place.
            if on, parcel.isHere { cell.accessoryView?.show(.unfurl.with(\.scale, 0.3).pace(.swoop)) }
        }
        updateCount()
        banner.text = "\(parcel.name) delivered"
        show(parcel.isHere)
    }

    private func configure(_ cell: ParcelCell, _ parcel: Parcel) {
        cell.picture.image = Photo.image(parcel.photo)
        // Kitestring: the card has a picture with the same ID, so this one flies there.
        cell.picture.matchedID = on ? parcel.photo : nil
        cell.nameLabel.text = parcel.name
        cell.detailLabel.text = parcel.isHere ? "Delivered" : parcel.arrival
        let tick = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))
        tick.tintColor = UIColor(.vermilion)
        tick.contentMode = .scaleAspectFit
        tick.frame = CGRect(x: 0, y: 0, width: 26, height: 26)
        cell.accessoryView = parcel.isHere ? tick : nil
        cell.accessibilityTraits = parcel.isHere ? [.button, .selected] : .button
    }

    private func show(_ isShown: Bool) {
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(hideBanner), object: nil)
        if on, isShown {
            // Kitestring: a banner that can be pushed away.
            banner.show(
                .rise.with(\.offsetY, 90).pace(.gust), hide: .reelIn.with(\.offsetY, 90), drag: .down, haptics: true
            )
        } else if on {
            banner.hide()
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
        countLabel.font = bold(.title2)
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
        ("A card that can be dragged away", "present(card, kite: .rise, at: .bottom,\n        drag: .down)"),
        ("The picture flies into the card", "cell.picture.matchedID = parcel.id\ncard.picture.matchedID = parcel.id"),
        ("Its parts arrive one by one", "[title, detail, track, button].show(.rise)"),
        ("The header follows the finger", "tableView.onScrollProgress(from: 0, to: 150) { … }"),
        ("The tick grows into place", "tick.show(.unfurl)"),
        ("A banner that can be pushed away", "banner.show(.rise, drag: .down)"),
    ]
}

private extension Pace {
    /// A little longer than the system's, so the eye can follow the picture, with a hint of a bounce.
    static let settle = Pace(duration: 0.46, bounce: 0.12)
}

private struct Parcel {
    let id: Int
    let name, arrival: String
    /// How many of the steps are done.
    let step: Int
    var isHere = false
    var photo: String { "item-\(id)" }

    static let steps = ["Packed", "On its way", "Nearby", "Here"]
    static let all = [
        Parcel(id: 0, name: "Headphones", arrival: "Today, 14:20 to 15:10", step: 2),
        Parcel(id: 1, name: "Instant camera", arrival: "Today, before 18:00", step: 2),
        Parcel(id: 2, name: "Canvas shoes", arrival: "Tomorrow morning", step: 1),
        Parcel(id: 3, name: "Leather backpack", arrival: "Tomorrow, before 20:00", step: 1),
        Parcel(id: 4, name: "Sunglasses", arrival: "Wednesday", step: 1),
        Parcel(id: 5, name: "Wrist watch", arrival: "Thursday", step: 0),
        Parcel(id: 6, name: "Day pack", arrival: "Thursday", step: 0),
        Parcel(id: 7, name: "Telephone headset", arrival: "Friday", step: 0),
    ]
}

private final class ParcelCell: UITableViewCell {
    let picture = UIImageView()
    let nameLabel = UILabel()
    let detailLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        picture.layer.cornerRadius = 12
        picture.layer.cornerCurve = .continuous
        nameLabel.font = .preferredFont(forTextStyle: .headline)
        detailLabel.font = .preferredFont(forTextStyle: .subheadline)
        detailLabel.textColor = .secondaryLabel
        for label in [nameLabel, detailLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        let words = UIStackView(arrangedSubviews: [nameLabel, detailLabel])
        words.axis = .vertical
        words.spacing = 3
        let row = UIStackView(arrangedSubviews: [picture, words])
        row.spacing = 16
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        separatorInset.left = 120
        let height = picture.heightAnchor.constraint(equalToConstant: 58)
        height.priority = .defaultHigh
        NSLayoutConstraint.activate([
            picture.widthAnchor.constraint(equalToConstant: 84),
            height,
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
        ])
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
}

/// A plain view controller. It closes itself with `dismiss(animated:)`, as any other.
private final class ParcelViewController: UIViewController {
    private let parcel: Parcel
    private let isLifted: Bool
    private let onToggle: () -> Void
    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    private let track = TrackView()
    private var button = UIButton()

    init(_ parcel: Parcel, isLifted: Bool, onToggle: @escaping () -> Void) {
        (self.parcel, self.isLifted, self.onToggle) = (parcel, isLifted, onToggle)
        super.init(nibName: nil, bundle: nil)
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        view.layer.cornerRadius = 48
        view.layer.cornerCurve = .continuous

        let picture = UIImageView(image: Photo.image(parcel.photo))
        picture.matchedID = isLifted ? parcel.photo : nil
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        picture.layer.cornerRadius = 38
        picture.layer.cornerCurve = .continuous

        titleLabel.text = parcel.name
        titleLabel.font = bold(.title1)
        detailLabel.text = parcel.isHere ? "Delivered" : parcel.arrival
        detailLabel.font = .preferredFont(forTextStyle: .body)
        detailLabel.textColor = .secondaryLabel
        for label in [titleLabel, detailLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        makeButton()

        let words = UIStackView(arrangedSubviews: [titleLabel, detailLabel, track, button])
        words.axis = .vertical
        words.spacing = 4
        words.setCustomSpacing(24, after: detailLabel)
        words.setCustomSpacing(26, after: track)
        for part in [picture, words] {
            part.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(part)
        }
        let bottom = words.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -22)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            picture.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            picture.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            picture.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            picture.heightAnchor.constraint(equalToConstant: 236),
            words.topAnchor.constraint(equalTo: picture.bottomAnchor, constant: 20),
            words.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 22),
            words.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -22),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 54),
            bottom,
        ])
        track.step = parcel.isHere ? 3 : isLifted ? 0 : parcel.step
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Kitestring: the parts arrive one after the other, and the line fills up.
        guard isLifted else { return }
        [titleLabel, detailLabel, track, button].show(after: 0.03, gap: 0.035)
        guard !parcel.isHere, parcel.step > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self, view.isUserInteractionEnabled else { return }
            UIView.animate(pace: .drift) { self.track.step = self.parcel.step }
        }
    }

    private func makeButton() {
        var configuration = parcel.isHere ? UIButton.Configuration.gray() : .filled()
        var title = AttributedString(parcel.isHere ? "Not here yet" : "I have it")
        title.font = .preferredFont(forTextStyle: .headline)
        configuration.attributedTitle = title
        configuration.cornerStyle = .capsule
        if !parcel.isHere { configuration.baseBackgroundColor = UIColor(.vermilion) }
        button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in self?.finish() })
        if isLifted { button.shrinkOnPress() }
    }

    private func finish() {
        guard isLifted, !parcel.isHere else { return dismiss(animated: true, completion: onToggle) }
        // The line runs to its end first.
        view.isUserInteractionEnabled = false
        detailLabel.text = "Delivered"
        Haptic.success.play()
        UIView.animate(pace: .steady) { self.track.step = 3 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
            guard let self else { return }
            dismiss(animated: true)
            // The tick follows as the picture lands in its row.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: onToggle)
        }
    }
}

/// The steps of a delivery on one line. Change `step` in an animation, and the line grows there.
private final class TrackView: UIView {
    var step = 0 { didSet { update() } }
    private let line = UIView()
    private let done = UIView()
    private let dots = Parcel.steps.map { _ in UIView() }
    private let labels = Parcel.steps.map { _ in UILabel() }

    init() {
        super.init(frame: .zero)
        line.backgroundColor = .systemGray5
        done.backgroundColor = UIColor(.vermilion)
        for bar in [line, done] {
            bar.layer.cornerRadius = 2
            addSubview(bar)
        }
        for dot in dots {
            dot.layer.cornerRadius = 7
            dot.layer.borderColor = UIColor.systemBackground.cgColor
            dot.layer.borderWidth = 2
            addSubview(dot)
        }
        for (label, text) in zip(labels, Parcel.steps) {
            label.text = text
            label.font = .systemFont(ofSize: 13, weight: .medium)
            addSubview(label)
        }
        isAccessibilityElement = true
        update()
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: 40) }

    override func layoutSubviews() {
        super.layoutSubviews()
        place()
    }

    private func update() {
        for (index, dot) in dots.enumerated() {
            dot.backgroundColor = index <= step ? UIColor(.vermilion) : .systemGray4
            labels[index].textColor = index == step ? .label : .secondaryLabel
        }
        accessibilityLabel = Parcel.steps[step]
        place()
    }

    private func place() {
        guard bounds.width > 0 else { return }
        let last = CGFloat(dots.count - 1)
        line.frame = CGRect(x: 0, y: 5, width: bounds.width, height: 4)
        done.frame = CGRect(x: 0, y: 5, width: bounds.width * CGFloat(step) / last, height: 4)
        for (index, dot) in dots.enumerated() {
            let part = CGFloat(index) / last
            dot.frame = CGRect(x: (bounds.width - 14) * part, y: 0, width: 14, height: 14)
            let size = labels[index].sizeThatFits(bounds.size)
            // The first and last words line up with the ends of the line.
            let x = index == 0 ? 0 : index == dots.count - 1 ? bounds.width - size.width : bounds.width * part - size.width / 2
            labels[index].frame = CGRect(x: x, y: 22, width: size.width, height: 18)
        }
    }
}

@MainActor private func bold(_ style: UIFont.TextStyle) -> UIFont {
    let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
    return UIFont(descriptor: descriptor.withSymbolicTraits(.traitBold) ?? descriptor, size: 0)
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
