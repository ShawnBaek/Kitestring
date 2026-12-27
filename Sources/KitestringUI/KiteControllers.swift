#if os(iOS)
import SwiftUI
import UIKit

/// `KiteDrawer` for UIKit: a menu behind the page, which slides aside with the finger.
///
///     let drawer = KiteDrawerController(menu: MenuViewController(), page: inbox)
///     window.rootViewController = drawer
///
///     kiteDrawer?.isOpen = true       // from any view controller inside
public final class KiteDrawerController: UIViewController {
    private let stage: KiteStage<Bool, KiteDrawerStyle>
    public let menu: UIViewController
    /// Set it to show another page, such as when a row of the menu is chosen.
    public var page: UIViewController {
        didSet {
            stage.objectWillChange.send()
            setNeedsStatusBarAppearanceUpdate()
        }
    }

    /// Opens and closes with the motion. Also changes when the user drags.
    public var isOpen: Bool {
        get { stage.place }
        set { stage.place = newValue }
    }
    public var style: KiteDrawerStyle {
        get { stage.style }
        set { stage.style = newValue }
    }
    public var motion: Kite {
        get { stage.motion }
        set { stage.motion = newValue }
    }
    public var haptics: Bool {
        get { stage.haptics }
        set { stage.haptics = newValue }
    }
    /// Called on every frame of the motion: 0 is closed, 1 is open. Move your own views with it.
    public var onProgress: ((Double) -> Void)? {
        get { stage.onProgress }
        set { stage.onProgress = newValue }
    }

    public init(menu: UIViewController, page: UIViewController, isOpen: Bool = false, style: KiteDrawerStyle = .standard) {
        self.menu = menu
        self.page = page
        stage = KiteStage(isOpen, style: style)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        fill(with: KiteStageView(stage: stage) { [unowned self] stage, place in
            KiteDrawer(isOpen: place, style: stage.style, motion: stage.motion, haptics: stage.haptics) {
                Embedded(controller: menu).ignoresSafeArea().background(ProgressReader(report: stage.report))
            } page: {
                Embedded(controller: page).id(ObjectIdentifier(page)).ignoresSafeArea()
            }
        })
    }

    public override var childForStatusBarStyle: UIViewController? { page }
    public override var childForStatusBarHidden: UIViewController? { page }
}

/// `KiteSheet` for UIKit: a sheet that rests at two heights above content that stays in use.
///
///     let screen = KiteSheetController(behind: MapViewController(), sheet: TodayViewController(), top: 90, peek: 120)
///     screen.onProgress = { p in searchBar.alpha = 1 - p }
///
///     kiteSheet?.isRaised = false     // from any view controller inside
public final class KiteSheetController: UIViewController {
    private let stage: KiteStage<Bool, KiteSheetStyle>
    public let behind: UIViewController
    public let sheet: UIViewController
    /// Space above the raised sheet, below the safe area.
    public var top: CGFloat { didSet { stage.objectWillChange.send() } }
    /// Height that stays visible when lowered, above the safe area.
    public var peek: CGFloat { didSet { stage.objectWillChange.send() } }

    /// Raises and lowers with the motion. Also changes when the user drags.
    public var isRaised: Bool {
        get { stage.place }
        set { stage.place = newValue }
    }
    public var style: KiteSheetStyle {
        get { stage.style }
        set { stage.style = newValue }
    }
    public var motion: Kite {
        get { stage.motion }
        set { stage.motion = newValue }
    }
    public var haptics: Bool {
        get { stage.haptics }
        set { stage.haptics = newValue }
    }
    /// Called on every frame of the motion: 0 is lowered, 1 is raised. Move your own views with it.
    public var onProgress: ((Double) -> Void)? {
        get { stage.onProgress }
        set { stage.onProgress = newValue }
    }

    public init(
        behind: UIViewController, sheet: UIViewController, isRaised: Bool = false,
        top: CGFloat = 80, peek: CGFloat = 110, style: KiteSheetStyle = .standard
    ) {
        self.behind = behind
        self.sheet = sheet
        self.top = top
        self.peek = peek
        stage = KiteStage(isRaised, style: style)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        fill(with: KiteStageView(stage: stage) { [unowned self] stage, place in
            KiteSheet(
                isRaised: place, top: top, peek: peek, style: stage.style, motion: stage.motion, haptics: stage.haptics
            ) {
                Embedded(controller: behind).ignoresSafeArea()
            } sheet: {
                Embedded(controller: sheet).ignoresSafeArea(edges: .bottom).background(ProgressReader(report: stage.report))
            }
        })
    }

    public override var childForStatusBarStyle: UIViewController? { behind }
    public override var childForStatusBarHidden: UIViewController? { behind }
}

/// `KiteFloatingSheet` for UIKit: a card that floats over content that stays in use, and stops at several heights.
///
///     let screen = KiteFloatingSheetController(behind: MapViewController(), sheet: PlacesViewController())
///     screen.stops = [.height(76), .fraction(0.45), .full]
///
///     kiteFloatingSheet?.stop = .full     // from any view controller inside
public final class KiteFloatingSheetController: UIViewController {
    private let stage: KiteStage<KiteStop, KiteFloatingSheetStyle>
    public let behind: UIViewController
    public let sheet: UIViewController
    /// Rides on the sheet, and fades above the middle.
    public let accessory: UIView?
    /// From low to high.
    public var stops: [KiteStop] { didSet { stage.objectWillChange.send() } }

    /// Moves there with the motion. Also changes when the user drags.
    public var stop: KiteStop {
        get { stage.place }
        set { stage.place = newValue }
    }
    public var style: KiteFloatingSheetStyle {
        get { stage.style }
        set { stage.style = newValue }
    }
    public var motion: Kite {
        get { stage.motion }
        set { stage.motion = newValue }
    }
    public var haptics: Bool {
        get { stage.haptics }
        set { stage.haptics = newValue }
    }
    /// Called on every frame of the motion: 0 is the lowest stop, 1 the highest. Move your own views with it.
    public var onProgress: ((Double) -> Void)? {
        get { stage.onProgress }
        set { stage.onProgress = newValue }
    }

    /// - Parameter accessory: Needs a height of its own, from its constraints or `intrinsicContentSize`.
    public init(
        behind: UIViewController, sheet: UIViewController, accessory: UIView? = nil,
        stops: [KiteStop] = [.height(76), .fraction(0.45), .full], stop: KiteStop? = nil,
        style: KiteFloatingSheetStyle = .standard
    ) {
        self.behind = behind
        self.sheet = sheet
        self.accessory = accessory
        self.stops = stops
        stage = KiteStage(stop ?? stops[0], style: style)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        fill(with: KiteStageView(stage: stage) { [unowned self] stage, place in
            KiteFloatingSheet(
                stop: place, stops: stops, style: stage.style, motion: stage.motion, haptics: stage.haptics
            ) {
                Embedded(controller: behind).ignoresSafeArea()
            } accessory: {
                if let accessory { EmbeddedView(view: accessory) }
            } sheet: {
                Embedded(controller: sheet).ignoresSafeArea().background(ProgressReader(report: stage.report))
            }
        })
    }

    public override var childForStatusBarStyle: UIViewController? { behind }
    public override var childForStatusBarHidden: UIViewController? { behind }
}

extension UIViewController {
    /// The drawer this view controller is in, like `navigationController`.
    public var kiteDrawer: KiteDrawerController? { ancestor() }
    /// The two-height sheet screen this view controller is in.
    public var kiteSheet: KiteSheetController? { ancestor() }
    /// The floating sheet screen this view controller is in.
    public var kiteFloatingSheet: KiteFloatingSheetController? { ancestor() }

    private func ancestor<Controller: UIViewController>() -> Controller? {
        sequence(first: self, next: \.parent).lazy.compactMap { $0 as? Controller }.first
    }

    fileprivate func fill(with content: some View) {
        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .clear
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

/// What a controller can change, and the SwiftUI component behind it shows.
@MainActor
private final class KiteStage<Place, Style>: ObservableObject {
    @Published var place: Place
    @Published var style: Style
    @Published var motion: Kite = .rise
    @Published var haptics = false
    var onProgress: ((Double) -> Void)?

    init(_ place: Place, style: Style) {
        self.place = place
        self.style = style
    }

    func report(_ progress: Double) { onProgress?(progress) }
}

private struct KiteStageView<Place, Style, Content: View>: View {
    @ObservedObject var stage: KiteStage<Place, Style>
    let content: (KiteStage<Place, Style>, Binding<Place>) -> Content

    var body: some View { content(stage, $stage.place) }
}

private struct ProgressReader: View {
    @Environment(\.kiteProgress) private var progress
    let report: (Double) -> Void

    var body: some View {
        Color.clear
            .onAppear { report(progress) }
            .onChange(of: progress) { report($0) }
    }
}

private struct Embedded: UIViewControllerRepresentable {
    let controller: UIViewController

    /// SwiftUI sets the light or dark look of what it gets, so it gets a container.
    /// Then your view controller keeps its own `overrideUserInterfaceStyle`.
    func makeUIViewController(context: Context) -> UIViewController {
        let container = UIViewController()
        container.view.backgroundColor = .clear
        container.addChild(controller)
        controller.view.frame = container.view.bounds
        controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.view.addSubview(controller.view)
        controller.didMove(toParent: container)
        return container
    }

    func updateUIViewController(_ container: UIViewController, context: Context) {}
}

private struct EmbeddedView: UIViewRepresentable {
    let view: UIView

    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ view: UIView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIView, context: Context) -> CGSize? {
        let width = proposal.width ?? UIView.layoutFittingCompressedSize.width
        let height = uiView.systemLayoutSizeFitting(
            CGSize(width: width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel
        ).height
        return CGSize(width: width, height: height)
    }
}
#endif
