import Kitestring
import SwiftUI
import UIKit

private var on: Bool { UserDefaults.standard.object(forKey: "isLifted") == nil || UserDefaults.standard.bool(forKey: "isLifted") }

/// UIKit: a standard collection view, the system's zoom and the system's sheet, with a few lines of Kitestring.
final class GalleryViewController: UICollectionViewController {
    private let stays = (0..<24).map { Stay.all[$0 * 5 % Stay.all.count] }

    init() {
        let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(0.5), heightDimension: .fractionalHeight(1)))
        let row = NSCollectionLayoutGroup.horizontal(
            layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(236)), repeatingSubitem: item, count: 2
        )
        row.interItemSpacing = .fixed(16)
        let section = NSCollectionLayoutSection(group: row)
        section.interGroupSpacing = 20
        section.contentInsets = .init(top: 8, leading: 20, bottom: 24, trailing: 20)
        super.init(collectionViewLayout: UICollectionViewCompositionalLayout(section: section))
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.backgroundColor = .systemBackground
        collectionView.register(StayCell.self, forCellWithReuseIdentifier: "stay")
    }

    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { stays.count }

    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "stay", for: indexPath)
        (cell as? StayCell)?.show(stays[indexPath.item])
        return cell
    }

    override func collectionView(
        _ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath
    ) {
        // Kitestring: cells arrive one after the other.
        if on { collectionView.kite(cell, at: indexPath) }
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let page = StayViewController(stays[indexPath.item])
        if on {
            // Kitestring: the page grows out of the picture.
            present(page, kiteFrom: (collectionView.cellForItem(at: indexPath) as? StayCell)?.picture, haptics: true)
        } else {
            page.modalPresentationStyle = .fullScreen
            present(page, animated: true)
        }
    }

    static let lines = [
        ("Cells arrive one after the other", "collectionView.kite(cell, at: indexPath)"),
        ("A cell gives under the finger", "cell.kitePress()"),
        ("The page grows out of the picture", "present(page, kiteFrom: cell.picture)"),
        ("Its parts arrive after it", "[titleLabel, noteLabel, button].kite()"),
        ("The picture follows the sheet", "sheet.kiteFollow(from: 0.5, to: 0.9) { … }"),
    ]
}

private final class StayCell: UICollectionViewCell {
    let picture = UIImageView()
    private let nameLabel = makeLabel(.headline)
    private let placeLabel = makeLabel(.subheadline, .secondaryLabel)

    override init(frame: CGRect) {
        super.init(frame: frame)
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        picture.layer.cornerRadius = 20
        picture.layer.cornerCurve = .continuous
        picture.setContentHuggingPriority(.defaultLow, for: .vertical)
        picture.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        for label in [nameLabel, placeLabel] { label.numberOfLines = 1 }
        let stack = UIStackView(arrangedSubviews: [picture, nameLabel, placeLabel])
        stack.axis = .vertical
        stack.spacing = 2
        stack.setCustomSpacing(10, after: picture)
        stack.frame = contentView.bounds
        stack.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        contentView.addSubview(stack)
        isAccessibilityElement = true
        accessibilityTraits = .button
        // Kitestring: gives under the finger.
        if on { kitePress() }
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func show(_ stay: Stay) {
        picture.image = StayPicture.image(for: stay)
        nameLabel.text = stay.name
        placeLabel.text = stay.place
        accessibilityLabel = "\(stay.name), \(stay.place)"
    }
}

/// The page of one stay.
private final class StayViewController: UIViewController {
    private let stay: Stay
    private let titleLabel = makeLabel(.largeTitle)
    private let placeLabel = makeLabel(.title3, .secondaryLabel)
    private let noteLabel = makeLabel(.body)
    private lazy var button = UIButton(configuration: filled("See the rooms"), primaryAction: UIAction { [weak self] _ in self?.openSheet() })

    init(_ stay: Stay) {
        self.stay = stay
        super.init(nibName: nil, bundle: nil)
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let picture = UIImageView(image: StayPicture.image(for: stay))
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        titleLabel.text = stay.name
        placeLabel.text = stay.place
        noteLabel.text = stay.note
        let close = UIButton(configuration: .gray(), primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        close.configuration?.image = UIImage(systemName: "xmark")
        close.configuration?.cornerStyle = .capsule
        close.configuration?.baseBackgroundColor = .systemBackground
        close.configuration?.baseForegroundColor = .label
        close.accessibilityLabel = "Close"

        let stack = UIStackView(arrangedSubviews: [titleLabel, placeLabel, noteLabel])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(20, after: placeLabel)
        for child in [picture, stack, button, close] {
            child.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(child)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            picture.topAnchor.constraint(equalTo: view.topAnchor),
            picture.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            picture.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            picture.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.5),
            stack.topAnchor.constraint(equalTo: picture.bottomAnchor, constant: 28),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            button.leadingAnchor.constraint(equalTo: stack.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: stack.trailingAnchor),
            button.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -12),
            close.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            close.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            close.widthAnchor.constraint(equalToConstant: 44),
            close.heightAnchor.constraint(equalToConstant: 44),
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Kitestring: the parts arrive after the page.
        if on { [titleLabel, placeLabel, noteLabel, button].kite() }
    }

    private func openSheet() {
        let rooms = RoomsViewController(stay)
        let sheet = rooms.sheetPresentationController
        sheet?.detents = [.medium(), .large()]
        sheet?.prefersGrabberVisible = true
        // Kitestring: the picture follows the sheet on its way up.
        if on { sheet?.kiteFollow(haptics: true) { [weak rooms] in rooms?.open($0) } } else { rooms.open(1) }
        present(rooms, animated: true)
    }
}

/// In the system's sheet: a picture that opens as the sheet goes up.
private final class RoomsViewController: UIViewController {
    private let stay: Stay
    private let picture = UIImageView()
    private var height: NSLayoutConstraint?

    init(_ stay: Stay) {
        self.stay = stay
        super.init(nibName: nil, bundle: nil)
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func open(_ progress: Double) {
        loadViewIfNeeded()
        height?.constant = 90 + 210 * progress
        picture.layer.cornerRadius = 20 + 12 * progress
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        picture.image = StayPicture.image(for: stay)
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        picture.layer.cornerRadius = 20
        picture.layer.cornerCurve = .continuous
        let title = makeLabel(.title2)
        title.text = "Rooms at \(stay.name)"
        let rows = stay.reasons.map { reason in
            let label = makeLabel(.body)
            label.text = "\(reason.title)\n\(reason.text)"
            return label
        }
        let stack = UIStackView(arrangedSubviews: [picture, title] + rows)
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        let height = picture.heightAnchor.constraint(equalToConstant: 90)
        self.height = height
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 32),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            height,
        ])
    }
}

@MainActor
private func makeLabel(_ style: UIFont.TextStyle, _ color: UIColor = .label) -> UILabel {
    let label = UILabel()
    label.font = .preferredFont(forTextStyle: style)
    label.adjustsFontForContentSizeCategory = true
    label.textColor = color
    label.numberOfLines = 0
    return label
}

@MainActor
private func filled(_ title: String) -> UIButton.Configuration {
    var configuration = UIButton.Configuration.borderedProminent()
    configuration.title = title
    configuration.buttonSize = .large
    configuration.cornerStyle = .capsule
    configuration.baseBackgroundColor = UIColor(.vermilion)
    return configuration
}

/// Each picture is drawn once.
@MainActor
private enum StayPicture {
    private static var images: [Int: UIImage] = [:]

    static func image(for stay: Stay) -> UIImage? {
        if let image = images[stay.id] { return image }
        let renderer = ImageRenderer(content: StayArt(stay: stay).frame(width: 402, height: 437))
        renderer.scale = 2
        images[stay.id] = renderer.uiImage
        return images[stay.id]
    }
}

/// The bridge from the SwiftUI list of samples.
struct GalleryDemo: View {
    var body: some View {
        Controller()
            .ignoresSafeArea()
            .navigationTitle("Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { AddedButton(lines: GalleryViewController.lines) }
    }

    private struct Controller: UIViewControllerRepresentable {
        func makeUIViewController(context: Context) -> GalleryViewController { GalleryViewController() }
        func updateUIViewController(_ controller: GalleryViewController, context: Context) {}
    }
}
