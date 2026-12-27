<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme-design/cover-dark.png">
  <img src="docs/readme-design/cover.png" width="936" alt="Kitestring. As progress goes from 0 to 1, a card on a fingertip's string becomes a kite.">
</picture>

> ### From a talk to a library
>
> Kitestring is made by **[Shawn Baek](https://github.com/ShawnBaek)**, an iOS engineer and former UX engineer.
> It began as a talk at **Let'Swift 2019** in Seoul, **Behind Scene of Delightful Experience**,
> about the craft behind motion like this. Much of the library is that talk, [turned into code](#from-the-talk-to-the-library).
>
> **[▶ Watch the talk](https://youtu.be/okWX5Ub-lUc)** &nbsp;·&nbsp; **[See the slides](https://www.slideshare.net/ssuserfc47fa/behind-scene-of-delightful-experience-letswift-2019)** &nbsp;·&nbsp; in Korean

<p align="center"><b>Your finger holds the string. Your views fly.</b></p>

<p align="center">
  <img src="docs/hero.webp" width="900" alt="Three apps side by side: a photo grows into its page, a search sheet comes up over a map, and a card with a parcel comes up from below.">
</p>

Build your screens the way Apple describes, in SwiftUI or UIKit. Kitestring is a light layer
on top: add a line, and the motion feels finished. Nothing to subclass. Remove the line, and
your screen is what it was. iOS 16+.

**Animations that follow your finger.** Kitestring turns a drag or a scroll into progress from 0 to 1.
At 0% you see the card in its list, at 100% the full page, and at 40% exactly what is in between.
Stop, and it stops. Drag back, and it goes back. Let go, and it finishes at the speed of your finger.
Position, size, corner radius, colour and opacity all use the same progress.

```swift
let progress = normalized(scrollY, from: 0, to: 120)   // 0 pt is 0, 60 pt is 0.5, 120 pt is 1
```

## Two libraries, one package

| | **Kitestring** | **KitestringUI** |
|---|---|---|
| For | Screens you already have | Parts you do not want to build |
| You write | Your own views, as always, and add a line | The content that goes inside |
| You get | Motion, dragging and haptics | The finished component, with its motion |
| Such as | `.show(when:)`, `.zoomCover`, `.customAlert`, `present(_:kite:)`, cells of a `UITableView` | `KiteDrawer`, `KiteFloatingSheet`, `KiteMorph`, `TypingDots`, `RollingNumber` |
| Works in | SwiftUI and UIKit | SwiftUI and UIKit, with the same styles |
| You can change | Every number of a motion | Every color, material, corner, size, shadow and motion |
| If you take it out | Your screen is what it was, without the motion | You replace the component |

**KitestringUI is built on Kitestring.** Its components use the same progress from 0 to 1, the same
springs and paces, and the same dragging and haptics, so both feel alike on one screen.

**Which one?** Start with Kitestring. Take KitestringUI when you need one of its components.
It brings Kitestring along, so you never need to add both.

## Install

1. In Xcode, choose **File > Add Package Dependencies…**
2. Paste `https://github.com/ShawnBaek/Kitestring` and set the rule to **Up to Next Major Version**, `0.0.1`.
3. Add **one** of the two libraries to your app, and import it:

```swift
import Kitestring        // motion for your own screens
import KitestringUI      // or: the components, with everything in Kitestring
```

<details>
<summary>In a <code>Package.swift</code></summary>

```swift
dependencies: [
    .package(url: "https://github.com/ShawnBaek/Kitestring", from: "0.0.1"),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "Kitestring", package: "Kitestring"),        // or "KitestringUI"
    ]),
]
```

</details>

## Your first line

Something is hidden, and a button brings it on the screen. Without Kitestring it is suddenly there.
With it, it floats up into place, and leaves the same way.

<p align="center">
  <img src="docs/first-line.webp" width="560" alt="The same button, twice. Without Kitestring the message is suddenly there. With Kitestring it floats up into place, and leaves the same way.">
</p>

**SwiftUI**

```swift
import Kitestring

struct ContentView: View {
    @State private var showsMessage = false      // your own Bool, with any name

    var body: some View {
        VStack {
            Button("Where is my order?") { showsMessage.toggle() }

            Text("It arrives today at 14:20")
                .show(when: showsMessage, .rise)     // true: rises in. false: leaves
        }
    }
}
```

**UIKit**

```swift
import Kitestring

@objc func orderButtonTapped() {
    messageLabel.show(.rise)                     // instead of messageLabel.isHidden = false
}

@objc func closeButtonTapped() {
    messageLabel.hide()                          // instead of messageLabel.isHidden = true
}
```

`show` and `hide` say what happens, and `.rise` says how. There are [more motions](#presets-and-paces) to choose from.

`when:` takes any condition, so an enum works too:

```swift
Text("Delivered")
    .show(when: status == .delivered, .rise)
```

## Four things to try

<table>
<tr>
<td align="center"><img src="docs/parcel.webp" width="200" alt="A card comes up from below, with the picture that was tapped"></td>
<td align="center"><img src="docs/search.webp" width="200" alt="A search bar over a map grows into a sheet, together with the keyboard"></td>
<td align="center"><img src="docs/scroll.webp" width="200" alt="While a listing scrolls, its title rises into the bar and a button arrives"></td>
<td align="center"><img src="docs/zoom.webp" width="200" alt="A photo card grows into its page and goes back"></td>
</tr>
<tr>
<td align="center"><b>A popup card</b><br><a href="#a-card-from-below">UIKit</a></td>
<td align="center"><b>A drawer over a map</b><br><a href="#a-drawer-over-a-map">KitestringUI</a></td>
<td align="center"><b>Follow the scroll</b><br><a href="#follow-the-scroll">SwiftUI</a> · <a href="#uitableview">UIKit</a></td>
<td align="center"><b>Open a card</b><br><a href="#open-a-card">SwiftUI</a> · <a href="#uicollectionview">UIKit</a></td>
</tr>
</table>

Every screen of the [example app](#example) is below, with its code:

- **[Kitestring](#kitestring-motion-for-your-own-screens)**, for your own screens: [SwiftUI](#swiftui), [UIKit](#uikit)
- **[KitestringUI](#kitestringui-ready-made-components)**, the components
- For both: [presets and paces](#presets-and-paces), [which motion for which component](#which-motion-for-which-component), [all options](#all-options)

## Kitestring: motion for your own screens

```swift
import Kitestring
```

### SwiftUI

Your views stay yours. These are modifiers on what you already have.

<table>
<tr>
<td width="250" valign="top"><img src="docs/trip.webp" width="230" alt="A custom alert appears over a booking, and fades away"></td>
<td valign="top">

#### Your own alert

Any view, with the exact motion of Apple's alert.

```swift
Trip()
    .customAlert(isPresented: $isAsking) {
        CancelAlert()
    }
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/scroll.webp" width="230" alt="While a listing scrolls, its title rises into the bar and a button arrives"></td>
<td valign="top">

#### Follow the scroll

Over the first 330 points, the title and the button arrive with the finger.

```swift
ScrollView { … }
    .toolbar {
        ToolbarItem(placement: .principal) {
            Text("Tower Nine").showWithProgress(.rise)
        }
    }
    .safeAreaInset(edge: .bottom) {
        BookButton().showWithProgress(.rise)
    }
    .scrollProgress(from: 0, to: 330)
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/zoom.webp" width="230" alt="A photo card grows into its page and goes back"></td>
<td valign="top">

#### Open a card

Mark the card, and say which page it opens. Pull the page down to close it.

```swift
ScrollView {
    ForEach(stays) { stay in
        StayCard(stay)
            .zoomSource(stay.id)
            .onTapGesture { selected = stay }
    }
}
.zoomCover(item: $selected) { stay in
    StayPage(stay)
}
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/pins.webp" width="230" alt="A picture leaves a grid, fills the screen, and goes back to its own gap"></td>
<td valign="top">

#### A grid of photos

The same as opening a card. The rest of the grid clears away.

```swift
Photo(pin.photo)
    .zoomSource(pin.id, radius: 18)
    .onTapGesture { selected = pin }

// on the view that fills the screen
.zoomCover(item: $selected, backdrop: .cleared) { pin in
    PinPage(pin)
}
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/basket.webp" width="230" alt="A total rolls as items are added, and a message drops in from above"></td>
<td valign="top">

#### A list with a message

A message that can be pushed away, and light over what is still loading.

```swift
Message()
    .show(when: $hasOrdered, .rise, drag: .up)

Suggestions()
    .shimmer(isLoading)
```

</td>
</tr>
</table>

### UIKit

Keep your table view, collection view, view controllers and delegates. Nothing to subclass.

#### UITableView

Three additions to a table view you already have. Take the ones you like:

```swift
override func viewDidLoad() {
    super.viewDidLoad()

    // 1. The header fades with the finger. Your delegate stays yours.
    tableView.onScrollProgress(from: 0, to: 150) { [weak self] progress in
        self?.header.alpha = 1 - progress
    }
}

override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
    tableView.show(cell, at: indexPath)                      // 2. rows arrive one after the other
}

override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    present(DetailPage(), growingFrom: tableView.cellForRow(at: indexPath))   // 3. the page grows out of its row
}
```

#### UICollectionView

<table>
<tr>
<td width="250" valign="top"><img src="docs/cell.webp" width="230" alt="A collection view cell opens a page, which is dragged back into the cell"></td>
<td valign="top">

The page grows out of the cell. Drag it back at any time.

```swift
func collectionView(
    _ view: UICollectionView,
    didSelectItemAt indexPath: IndexPath
) {
    present(
        PhotoPage(),
        growingFrom: view.cellForItem(at: indexPath)
    )
}
```

Cells arrive one after the other as you scroll:

```swift
func collectionView(
    _ view: UICollectionView,
    willDisplay cell: UICollectionViewCell,
    forItemAt indexPath: IndexPath
) {
    view.show(cell, at: indexPath)
}
```

</td>
</tr>
</table>

A cell can also give under the finger: call `cell.shrinkOnPress()` once, when the cell is made.
With a navigation controller, use `pushViewController(page, growingFrom: cell)`.

#### Any view controller

<table>
<tr>
<td width="250" valign="top"><img src="docs/parcel.webp" width="230" alt="A row's picture flies into a card that comes up from below, and returns to the row"></td>
<td valign="top">

#### A card from below

One line instead of `present(card, animated: true)`. Close it with `dismiss(animated:)`, as always.

```swift
present(
    card, kite: .rise,
    at: .bottom, drag: .down
)
```

Let the tapped picture fly into the card:

```swift
cell.picture.matchedID = parcel.id
card.picture.matchedID = parcel.id
```

Leave out `at: .bottom`, and it floats in the middle.

</td>
</tr>
<tr>
<td valign="top"><img src="docs/trip.webp" width="230" alt="A custom alert appears over a booking, and fades away"></td>
<td valign="top">

#### Your own alert in UIKit

Any view controller, with the exact motion of `UIAlertController`.

```swift
presentAlert(myAlert)

myAlert.dismiss(animated: true)
```

</td>
</tr>
</table>

#### Any view, button or sheet

```swift
card.show(.rise, drag: .down)                                // show it, and let it be dragged away
[titleLabel, textLabel, button].show(.rise)                  // one after the other, in viewWillAppear
button.shrinkOnPress()                                       // gives under the finger
UIView.animate(pace: .breeze) { button.alpha = 1 }           // at one of the paces below

sheetPresentationController?.onProgress(from: 0.5, to: 0.9) { progress in
    self.picture.alpha = progress                            // follows Apple's own sheet
}
```

## KitestringUI: ready-made components

```swift
import KitestringUI
```

A few things have no modifier, because they need to lay out the whole motion themselves. Your content
goes inside. Use the system's component first when it does what you need:

| Component | Use the system's instead when |
|---|---|
| `KiteFloatingSheet`, `KiteSheet` | A sheet with `presentationDetents` is enough, and nothing has to follow it on the way |
| `KiteDrawer` | A `TabView` or `NavigationSplitView` fits the app |
| `KiteMorph` | The view opens a new page. Then `zoomCover` is simpler |
| `RollingNumber` | You only need `.contentTransition(.numericText())` |
| `TypingDots`, `TypewriterText` | The system has none |

<table>
<tr>
<td width="250" valign="top"><img src="docs/search.webp" width="230" alt="A search bar over a map grows into a sheet, together with the keyboard"></td>
<td valign="top">

### A drawer over a map

It rests at the heights you give it, and follows the finger in between.

```swift
@State private var stop = KiteStop.height(76)

KiteFloatingSheet(
    stop: $stop,
    stops: [.height(76), .fraction(0.45), .full]
) {
    MapView()
} sheet: {
    SearchBar()
    Places()
}
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/island.webp" width="230" alt="A sheet over a map is lowered, and the map's own buttons appear"></td>
<td valign="top">

### A sheet that makes room

What the map needs appears as the sheet goes down.

```swift
KiteSheet(isRaised: $isRaised, top: 96, peek: 84) {
    MapView()
    SearchField().hideWithProgress()
} sheet: {
    Today()
}
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/clubs.webp" width="230" alt="The page slides aside, and a menu arrives row by row"></td>
<td valign="top">

### A side menu

The page slides aside with the finger. The rows arrive one by one.

```swift
KiteDrawer(isOpen: $isOpen) {
    ForEach(0..<clubs.count, id: \.self) { i in
        ClubRow(clubs[i])
            .showWithProgress(.fade, timing: .step(i))
    }
} page: {
    Feed()
}
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/player.webp" width="230" alt="A mini player turns into the full player"></td>
<td valign="top">

### Turn one view into another

Give the same name to the same thing on both sides.

```swift
KiteMorph(isOpen: $isOpen) {
    HStack {
        Cover().frame(width: 46, height: 46).matchedID("cover")
        Text("Loose Thread").matchedID("title")
    }
    .onTapGesture { isOpen = true }
} to: {
    VStack {
        Cover().frame(width: 300, height: 300).matchedID("cover")
        Text("Loose Thread").font(.largeTitle).matchedID("title")
    }
    .onTapGesture { isOpen = false }
}
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/chat.webp" width="230" alt="A message is sent, dots show that someone is typing, and their bubble grows into the reply"></td>
<td valign="top">

### A chat

One bubble from the dots to the last word: it grows into the reply.

```swift
ZStack(alignment: .topLeading) {
    if let reply {
        TypewriterText(reply)
    } else {
        TypingDots()
    }
}
.padding()
.background(.white)
.clipShape(.rect(cornerRadius: 22))

withAnimation(.steady) { reply = answer }
```

</td>
</tr>
<tr>
<td width="250" valign="top"><img src="docs/split.webp" width="230" alt="The digits of an amount roll, and a receipt lands from below"></td>
<td valign="top">

### Rolling digits

For a price, a score or a counter.

```swift
RollingNumber(
    share, format: .currency(code: "USD")
)
```

</td>
</tr>
</table>

### The same in UIKit

<table>
<tr>
<td width="250" valign="top"><img src="docs/places.webp" width="230" alt="A sheet over a map stops at three heights, then a side menu changes it to a dark style"></td>
<td valign="top">

Every component has a UIKit version. It takes your view controllers and has the same styles.
Here a `UITableViewController` is in the sheet, an `MKMapView` behind it, and a side menu around both.

```swift
KiteDrawerController(
    menu: LooksViewController(),
    page: KiteFloatingSheetController(
        behind: MapViewController(),
        sheet: PlacesViewController()
    )
)
```

</td>
</tr>
</table>

| SwiftUI | UIKit |
|---|---|
| `KiteDrawer` | `KiteDrawerController(menu:page:)` |
| `KiteSheet` | `KiteSheetController(behind:sheet:)` |
| `KiteFloatingSheet` | `KiteFloatingSheetController(behind:sheet:)` |
| `KiteMorph` | `KiteMorphView(from:to:)` |
| `RollingNumber`, `TypingDots`, `TypewriterText` | `KiteHostView(RollingNumber(10))` |

```swift
// A drawer over a map
let screen = KiteFloatingSheetController(
    behind: MapViewController(), sheet: PlacesViewController(),
    stops: [.height(76), .fraction(0.45), .full]
)
screen.onProgress = { p in locationButton.alpha = 1 - p }    // on every frame, from 0 to 1

// A side menu
window.rootViewController = KiteDrawerController(menu: MenuViewController(), page: screen)
```

From any view controller inside, reach them as you reach a `navigationController`:

```swift
kiteFloatingSheet?.stop = .full
kiteDrawer?.isOpen = true
kiteDrawer?.page = SettingsViewController()                  // show another page
```

### Make it yours

Each component comes with a look, and every part of it can be changed. The content is always your own
view. The rest is in a style: start from `.standard`, and change what you like. A background can be
a color, a gradient or a material.

```swift
// SwiftUI
KiteFloatingSheet(
    stop: $stop,
    style: .standard
        .with(\.margin, 0)
        .with(\.radius, 18)
        .with(\.background, .ultraThinMaterial)
        .with(\.raisedBackground, Color.black)
        .with(\.handle, KiteHandle(.red, size: CGSize(width: 56, height: 4))),
    motion: .rise.pace(.gust)
) { MapView() } sheet: { Places() }

// UIKit, also while it is on the screen
screen.style = .standard.with(\.radius, 18).with(\.background, .ultraThinMaterial)
screen.motion = .rise.pace(.gust)
screen.haptics = true
```

| Style | What it holds |
|---|---|
| `KiteDrawerStyle` | `edge`, `width`, `radius`, `pageScale`, `menuShift`, `background`, `pageBackground`, `veil`, `shadow`, `closesOnTap` |
| `KiteSheetStyle` | `radius`, `background`, `borderColor`, `borderWidth`, `shadow`, `veil`, `handle` |
| `KiteFloatingSheetStyle` | `margin`, `radius`, `background`, `raisedBackground`, `borderColor`, `borderWidth`, `shadow`, `veil`, `handle` |
| `TypingDots.Style` | `count`, `size`, `spacing`, `color`, `shape`, `height`, `restingOpacity`, `period`, `delay`, `label` |
| `TypewriterText.Style` | `color`, `charactersPerSecond`, `softness`, `delay` |

To draw your own handle, set `.with(\.handle, .hidden)` and put it in the sheet's content.
`KiteMorph` has no look of its own: both sides are your views.

## Presets and paces

A preset is how something moves. Use it wherever something comes or goes:

```swift
CardView().show(when: isOpen, .unfurl, hide: .fade)          // SwiftUI: no `if`, no `withAnimation`

card.show(.unfurl)                                           // UIKit
card.hide(.fade)
```

| Preset | Motion |
|---|---|
| `.rise` | Floats up into place (default for appearing) |
| `.unfurl` | Grows in place with a small bounce |
| `.reelIn` | Is drawn back (default for going away) |
| `.fade` | Only fades |
| `.alert`, `.alertAway` | How a system alert comes and goes |

Combine any preset with a pace:

| Pace | Feel | Duration, bounce |
|---|---|---|
| `.steady` | The system's own pace. The default | 0.344 s, 0 |
| `.alert` | The system alert's own pace | 0.275 s, 0 |
| `.breeze` | Light and quick | 0.25 s, 0 |
| `.gust` | Quick, with a small bounce | 0.35 s, 0.2 |
| `.drift` | Slow and calm | 0.6 s, 0 |
| `.swoop` | Swings past and back | 0.5 s, 0.35 |

```swift
CardView().show(when: isOpen, .rise.pace(.gust))

withAnimation(.breeze) { isOn.toggle() }                 // any SwiftUI change
UIView.animate(pace: .breeze) { button.alpha = 1 }       // any UIKit change

extension Kite {                                         // or your own preset
    static let drop = Kite.rise.with(\.offsetY, -60).pace(.gust)
}
```

## Which motion for which component

| Component | Use | Pace | Haptic |
|---|---|---|---|
| Button press, toggle, icon | `withAnimation(.breeze)` | `.breeze` | `.light`, only if it changes something |
| Toast, banner | `.show(when:, .rise.pace(.gust), drag: .up)`; from above with `offsetY: -60` | `.gust` in, `.steady` out | `.success`, `.warning` or `.error` |
| Alert, small dialog | `.customAlert(isPresented:)`, `presentAlert(alert)` in UIKit | `.alert` | None |
| Card or popup in UIKit | `present(card, kite: .rise, at: .bottom, drag: .down)` | `.steady` | `.soft` on arrival |
| Page out of a cell, UIKit | `present(page, growingFrom: cell)` | Apple's zoom | `.soft` on arrival, `.light` when dragged back |
| Cells of a list, UIKit | `collectionView.show(cell, at: indexPath)` | `.steady` | None |
| Press on a cell or button, UIKit | `cell.shrinkOnPress()` | `.breeze`, `.gust` back | None |
| Menu, tooltip | `.show(when:, .fade)` | `.breeze` | None |
| Bottom card, receipt | `.show(when:, .rise, drag: .down)` | `.steady` | `.soft` on arrival |
| Card or photo to its page | `zoomCover` | `.steady` | `.soft` |
| Mini player to full player | `KiteMorph` with `travel` | `.steady` | `.rigid` halfway through a drag |
| Side menu | `KiteDrawer`, rows with `showWithProgress(timing: .step(i))` | `.steady` | `.rigid` halfway through a drag |
| Sheet over a map | `KiteSheet` | `.steady` | `.rigid` halfway through a drag |
| Search bar that grows into a page | `KiteFloatingSheet` | `.steady` | `.rigid` each time a drag passes to another stop |
| Header, title or button that changes on scroll | `scrollProgress` with `showWithProgress` | None, it follows the finger | None |
| Chat bubble | `.show(.rise.pace(.gust))` | `.gust` | None |
| Waiting for a person or an AI reply | `TypingDots`, then `TypewriterText` | Built in | None |
| Loading content | `.shimmer()` | Built in | None |
| Price, score, counter | `RollingNumber` | Built in | `.light` if the user changed it |
| Like, goal reached | `withAnimation(.swoop)` | `.swoop` | `.success` |
| Background, colour theme | `withAnimation(.drift)` | `.drift` | None |

Four rules of thumb:

- **Large things do not bounce.** Keep `.gust` and `.swoop` for things smaller than half the screen.
- **What people see often should be quick.** Save `.swoop` for rare moments.
- **Things leave the way they came.** If it rose from below, let it be dragged down.
- **One haptic per event,** at the moment something lands or a drag crosses its limit.

## All options

Open the ones you need.

<details>
<summary><b>Drag to dismiss, and interrupting</b></summary>

```swift
CardView().show(when: $isOpen, .rise, drag: .down, haptics: true)   // SwiftUI
card.show(.rise, drag: .down, haptics: true)                        // UIKit
```

Every motion can be interrupted. Reverse it halfway or catch the view while it moves,
and it continues from where it is. Let go, and it keeps your finger's speed.

</details>

<details>
<summary><b>Cards and popups in UIKit</b></summary>

The constraints of the page decide its height. A popup in the middle needs a width too:
`preferredContentSize = CGSize(width: 320, height: 0)`. A tap beside it closes it, unless
`isModalInPresentation` is set.

</details>

<details>
<summary><b>Alerts: what Apple does, and how to change it</b></summary>

<img src="docs/alert.webp" width="480" alt="Left, an alert of our own. Right, the system's. Both arrive and leave in step">

Left, a custom alert. Right, `UIAlertController`. Draw the alert any way you like, and one line gives it
the system's motion, with the dimming behind it:

```swift
// SwiftUI
Trip().customAlert(isPresented: $isAsking) {
    MyAlert()                                                // any view, with its own background
}

// UIKit
presentAlert(myAlert)                                        // any view controller
myAlert.dismiss(animated: true)
```

What the system does, read from a running `UIAlertController` on iOS 27.3:

| | Alert | Dimming behind it |
|---|---|---|
| Coming | Scale 1.2 to 1, opacity 0 to 1 | 0 to 20% black, 48% in dark mode |
| Going | Opacity 1 to 0. The size does not change | Back to 0 |
| Spring | 0.275 s, no bounce | The same one, at the same moment |

Change any part of it: `presentAlert(myAlert, kite: .unfurl, dim: .black.withAlphaComponent(0.4))`.

</details>

<details>
<summary><b>Lists, zooms and sheets in UIKit</b></summary>

Keep Apple's collection view, zoom and sheet. Kitestring adds what they leave out:

| | Apple does | Kitestring adds |
| --- | --- | --- |
| A cell opens a page | the zoom, and dragging back (iOS 18) | haptics, and a simpler version for iOS 16 and 17 |
| The parts of that page | – | they arrive one after the other |
| Cells | insert, delete, reorder | they arrive one after the other as you scroll, and give under the finger |
| A sheet | detents, grabber, dragging | progress on every frame, and a haptic half way |

Cells arrive once per place, and fast scrolling leaves them alone. On the way back, the cell is looked
up again, so reuse is not a problem.

`from` and `to` are how much of the screen's height the sheet covers. On iOS 16 and 17,
`present(_:growingFrom:)` grows and fades the whole page, without matching the cell's picture,
and `pushViewController(_:growingFrom:)` is a normal push.

</details>

<details>
<summary><b>Opening a card into its page</b></summary>

Mark the picture, and say which page it opens. The page grows out of it, can be pulled
down to close, and returns to the same place.

```swift
@State private var selected: Photo?

ScrollView {
    ForEach(photos) { photo in
        Thumbnail(photo)
            .zoomSource(photo.id, radius: 18)
            .onTapGesture { selected = photo }
    }
}
.zoomCover(item: $selected, backdrop: .blurred) { photo in   // or .dimmed, .cleared
    PhotoPage(photo)
}
```

Apply `zoomCover` to the view that fills the screen. Keep the navigation bar as it is while the
page opens: showing or hiding it changes the safe area, and the content behind jumps. Leave the
status bar alone too: hiding it as a motion starts can hold the screen for a moment. Scroll views inside the page keep
working: pulling down only closes the page when they are at the top.

</details>

<details>
<summary><b>KitestringUI: turning one view into another, also in UIKit</b></summary>

Give the same `matchedID` to elements on both sides. Position, size, corner radius, colour
and font change together; elements without a partner fade.

```swift
KiteMorph(isOpen: $isOpen, travel: 520) {
    HStack {
        Image("cover").resizable().matchedID("cover", surface: KiteSurface(radius: 9)).frame(width: 46, height: 46)
        Text(title).font(.headline).matchedID("title")
    }
    .matchedBackground("card", KiteSurface(.black, radius: 20))
} to: {
    VStack {
        Image("cover").resizable().matchedID("cover", surface: KiteSurface(radius: 28)).aspectRatio(1, contentMode: .fit)
        Text(title).font(.largeTitle).matchedID("title")
    }
    .matchedBackground("card", KiteSurface(.black, radius: 44))
}
```

```swift
// UIKit
mini.titleLabel.matchedID = "title"
full.titleLabel.matchedID = "title"

let morph = KiteMorphView(from: mini, to: full)
morph.travel = 520            // follow the finger
morph.open()                  // or animate
morph.timing["title"] = KiteTiming(from: 0.2, curve: .easeOut)
```

</details>

<details>
<summary><b>KitestringUI: drawers, sheets, and a search that opens with the keyboard</b></summary>

These three hold the whole screen. Use them when no system component does what you need;
for a normal sheet, keep `.sheet` with `presentationDetents`.

```swift
KiteDrawer(isOpen: $isOpen) {
    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
        MenuRow(item).showWithProgress(.fade, timing: .step(index))  // one by one
    }
} page: {
    Inbox()
}

KiteSheet(isRaised: $isRaised, top: 90, peek: 110) {
    MapView()
    SearchBar().hideWithProgress()                               // only while lowered
} sheet: {
    Today()
}
```

`KiteFloatingSheet` floats over content that stays in use, and rests at as many heights as you give it.
Low down it is a small bar. On its way up it widens to the edges and turns solid.

```swift
@State private var stop = KiteStop.height(76)

KiteFloatingSheet(stop: $stop, stops: [.height(76), .fraction(0.45), .full]) {
    MapView()
} accessory: {
    MapButtons()                                                 // rides on the sheet
} sheet: {
    SearchBar()
    Places().showWithProgress(.fade, timing: KiteTiming(from: 0, to: 0.3))
}
```

Progress is spread evenly over the stops, so with three of them the middle one is always 0.5.

To open a search as Apple Maps does, focus the field at the moment the sheet starts.
The sheet moves at the keyboard's pace, so the two come up, and go down, as one:

```swift
Button("Search") { isSearching = true; stop = .full }

TextField("Search", text: $words)
    .focused($isTyping)
    .disabled(!isSearching)                                      // or SwiftUI may focus it again on closing
    .onChange(of: isSearching) { isTyping = $0 }
```

`showWithProgress` ties any view to the progress of the zoom, drawer or sheet around it.
For your own effects, read the same number with `@Environment(\.kiteProgress)`.

In UIKit, `KiteDrawerController`, `KiteSheetController` and `KiteFloatingSheetController` report the same number to `onProgress`.

</details>

<details>
<summary><b>KitestringUI: text effects, also in UIKit</b></summary>

```swift
TypingDots()                                   // someone is typing
TypewriterText(reply)                          // letter by letter, also for streamed text
RollingNumber(price, format: .currency(code: "USD"))
Text("Thinking").shimmer()
```

In UIKit, wrap any of them: `KiteHostView(TypingDots())`.

</details>

<details>
<summary><b>Following the finger</b></summary>

Put `scrollProgress` on a `ScrollView` or `List`, and `showWithProgress` on what should move with it,
toolbar items included. Each view can take its own part of the way:

```swift
List { … }
    .safeAreaInset(edge: .bottom) {
        BuyButton().showWithProgress(.rise, timing: KiteTiming(from: 0.6))
    }
    .scrollProgress(from: 0, to: 330)
```

In UIKit it works beside your own delegate:

```swift
tableView.onScrollProgress(from: 0, to: 150) { [weak self] progress in
    self?.header.alpha = 1 - progress
}
```

For anything else, give a start and an end, and get progress from 0 to 1:

```swift
let p = normalized(scrollY, from: 0, to: 120)
header.alpha = 1 - p

let soft = normalized(scrollY, from: 0, to: 120, curve: .easeOut)
```

</details>

## Keep it fast

At 120 Hz a frame has 8.3 ms. Kitestring lays content out once and then only moves,
scales and fades it. `zoomCover` also builds the page before the picture starts to move,
so a heavy page does not cost frames during the motion. What you put inside still matters:

| Costs a lot | Lighter choice |
|---|---|
| `backdrop: .blurred` over a long or busy screen | `.dimmed` or `.cleared` |
| Loading data or decoding a photo while the page opens | Show `TypingDots` or a shimmer first, and decode the photo before |
| Animating `frame`, `padding` or font size on every frame | `show`, `matchedID` or `scaleEffect` |
| Reading `kiteProgress` high up in a page | Read it in the smallest view that needs it, or use `showWithProgress` |
| `shimmer()` on every row | One `shimmer()` on their container |
| Large shadows on many moving views | One shadow on the container |

## 60 and 120 frames per second

Motion is calculated from time, so it has the same speed on every display. On iPhones with
ProMotion, add this to your app's Info.plist to unlock 120 Hz:

```xml
<key>CADisableMinimumFrameDurationOnPhone</key><true/>
```

## What it is based on

| Choice | Source |
|---|---|
| Motion can be interrupted, is brief, and leaves the way it came | [HIG: Motion](https://developer.apple.com/design/human-interface-guidelines/motion) |
| Haptics are off until you ask, and mark single events | [HIG: Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) |
| One shared display link, 80 to 120 Hz for large motion | [Optimizing for ProMotion displays](https://developer.apple.com/documentation/quartzcore/optimizing-iphone-and-ipad-apps-to-support-promotion-displays) |
| Springs described by `duration` and `bounce` | [SwiftUI `Spring`](https://developer.apple.com/documentation/swiftui/spring) |
| `.steady`: 0.344 s without bounce | Measured from the system's present and dismiss on iOS 27.3. Apple does not document this number. |
| `.alert`: 0.275 s without bounce, and its dimming | Read from the springs of a running `UIAlertController` on iOS 27.3 |
| The other paces and the component guide | Our own recommendations, in line with the guidelines above |

### From the talk to the library

| In the talk | In Kitestring |
|---|---|
| A view appears in 150 to 350 ms | `.steady`, `.breeze`, `.gust` and `.alert` are all in that range |
| Slow in, slow out | Springs everywhere, so nothing starts or stops with a jerk |
| An animation can be paused, reversed and continued | Every motion can be caught halfway, and keeps its speed |
| Progress as one number, from 0 to 1 | `normalized`, `scrollProgress`, `showWithProgress`, `kiteProgress` |
| Secondary action | `[title, detail, button].show(.rise)`: the parts follow the whole |
| A gradient that moves while content loads | `.shimmer()` |

When Reduce Motion is on, presets become fades and `KiteMorph` cross-fades in place.
In UIKit, `show` and `hide` control the view's `alpha`, `transform` and `isHidden`.

## Example

Open `Example/KitestringExample.xcodeproj`. Listing, Basket, Trip (SwiftUI), Parcels and Gallery (UIKit)
are standard screens. Places shows the KitestringUI sheets and drawer in UIKit, in different styles. The wind button in each lists the lines that were added, and turns them off to compare.

Launch arguments for measuring:

- `-FrameMeter YES` logs frame times, and every turn that needs more than 8.3 ms.
- `-Rehearse stays` (or `posters`, `player`, `parcels`, `clubs`, `island`, `nearby`, `search`, `trip`, `basket`, `chat`, `split`, `places`, `first`) opens and closes a screen by itself.
- `-Pause 0.12` reverses each motion before it ends. `-Slow YES` lets you catch it by hand.

Measure a Release build on a real iPhone. The simulator only runs at 60 Hz.

Photos in the example app are from Unsplash. [PHOTOS.md](Example/PHOTOS.md) names every photographer.

## License

MIT. See [LICENSE](LICENSE). The photos in the example app are under the [Unsplash License](https://unsplash.com/license).
