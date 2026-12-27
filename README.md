<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme-design/cover-dark.png">
  <img src="docs/readme-design/cover.png" width="936" alt="Kitestring. As progress goes from 0 to 1, a card on a fingertip's string becomes a kite.">
</picture>

<p align="center"><b>Your finger holds the string. Your views fly.</b></p>

<p align="center">
  <img src="docs/hero.webp" width="900" alt="Three apps side by side: a photo grows into its page, a mini player opens into the full player, and a pin opens from a grid. Each returns to its place.">
</p>

Build your screens the way Apple describes, in SwiftUI or UIKit. Kitestring is a light layer
on top: add a line, and the motion feels finished. Nothing to subclass. Remove the line, and
your screen is what it was. iOS 16+.

## Install

1. In Xcode, choose **File > Add Package Dependencies…**
2. Paste `https://github.com/ShawnBaek/Kitestring`, set the rule to **Branch**, `main`, and add it to your app.
3. Import it where you need it:

```swift
import Kitestring
```

The repository is private for now, so Xcode needs a GitHub account that has access to it.

<details>
<summary>In a <code>Package.swift</code></summary>

```swift
dependencies: [
    .package(url: "https://github.com/ShawnBaek/Kitestring", branch: "main"),
],
targets: [
    .target(name: "YourApp", dependencies: ["Kitestring"]),
]
```

</details>

## Your first line

Show and hide a view. That is all of it:

```swift
import SwiftUI
import Kitestring

struct ContentView: View {
    @State private var isShown = false

    var body: some View {
        VStack {
            Button("Tap me") { isShown.toggle() }

            Text("Hello!")
                .kite(isShown: isShown)      // this line
        }
    }
}
```

In UIKit:

```swift
label.kite()                   // show
label.kite(isShown: false)     // hide
```

## Four things to try

<table>
<tr>
<td width="250"><img src="docs/zoom.webp" width="230" alt="A photo card grows into its page and goes back"></td>
<td>

### Open a card · SwiftUI

Mark the card, and say which page it opens. Pull the page down to close it.

```swift
ScrollView {
    ForEach(stays) { stay in
        StayCard(stay)
            .kiteSource(stay.id)
            .onTapGesture { selected = stay }
    }
}
.kiteZoom(item: $selected) { stay in
    StayPage(stay)
}
```

</td>
</tr>
<tr>
<td><img src="docs/scroll.webp" width="230" alt="While a listing scrolls, its title rises into the bar and a button arrives"></td>
<td>

### Follow the scroll · SwiftUI

Over the first 330 points, the title and the button arrive with the finger.

```swift
ScrollView { … }
    .toolbar {
        ToolbarItem(placement: .principal) {
            Text("Tower Nine").kiteFollows(.rise)
        }
    }
    .safeAreaInset(edge: .bottom) {
        BookButton().kiteFollows(.rise)
    }
    .kiteScroll(from: 0, to: 330)
```

</td>
</tr>
<tr>
<td><img src="docs/player.webp" width="230" alt="A mini player turns into the full player"></td>
<td>

### Turn one view into another · SwiftUI

Give the same name to the same thing on both sides.

```swift
KiteMorph(isOpen: $isOpen) {
    HStack {
        Cover().frame(width: 46, height: 46).kiteID("cover")
        Text("Loose Thread").kiteID("title")
    }
    .onTapGesture { isOpen = true }
} to: {
    VStack {
        Cover().frame(width: 300, height: 300).kiteID("cover")
        Text("Loose Thread").font(.largeTitle).kiteID("title")
    }
    .onTapGesture { isOpen = false }
}
```

</td>
</tr>
<tr>
<td><img src="docs/cell.webp" width="230" alt="A collection view cell opens a page, which is dragged back into the cell"></td>
<td>

### Open a page from a cell · UIKit

Your collection view stays as it is.

```swift
func collectionView(
    _ view: UICollectionView,
    didSelectItemAt indexPath: IndexPath
) {
    present(
        PhotoPage(),
        kiteFrom: view.cellForItem(at: indexPath)
    )
}
```

</td>
</tr>
</table>

The rest of this page has every option. The recordings come from the [example app](#example).

## Show and hide in one line

```swift
// SwiftUI: no `if`, no `withAnimation`
CardView().kite(isShown: isShown)

// UIKit
card.kite()
card.kite(isShown: false)
```

Pick a different feel when you want one:

```swift
CardView().kite(isShown: isShown, appear: .unfurl, dismiss: .fade)
```

| Preset | Motion |
|---|---|
| `.rise` | Floats up into place (default for appearing) |
| `.unfurl` | Grows in place with a small bounce |
| `.reelIn` | Is drawn back (default for going away) |
| `.fade` | Only fades |

Combine any preset with a pace:

| Pace | Feel | Duration, bounce |
|---|---|---|
| `.steady` | The system's own pace. The default | 0.344 s, 0 |
| `.breeze` | Light and quick | 0.25 s, 0 |
| `.gust` | Quick, with a small bounce | 0.35 s, 0.2 |
| `.drift` | Slow and calm | 0.6 s, 0 |
| `.swoop` | Swings past and back | 0.5 s, 0.35 |

```swift
CardView().kite(isShown: isShown, appear: .rise.pace(.gust))

withAnimation(.kite(.breeze)) { isOn.toggle() }          // any SwiftUI change
UIView.kite(.breeze) { button.alpha = 1 }                // any UIKit change

extension Kite {                                         // or your own preset
    static let drop = Kite.rise.with(\.offsetY, -60).pace(.gust)
}
```

## Which motion for which component

| Component | Use | Pace | Haptic |
|---|---|---|---|
| Button press, toggle, icon | `withAnimation(.kite(.breeze))` | `.breeze` | `.light`, only if it changes something |
| Toast, banner | `.kite(appear: .rise.pace(.gust), drag: .up)`; from above with `offsetY: -60` | `.gust` in, `.steady` out | `.success`, `.warning` or `.error` |
| Alert, small dialog | `.kite(appear: .unfurl, dismiss: .fade)` | `.gust` in, `.breeze` out | None |
| Popup in UIKit | `present(popup, kite: .rise, drag: .down)` | `.steady` | `.soft` on arrival |
| Page out of a cell, UIKit | `present(page, kiteFrom: cell)` | Apple's zoom | `.soft` on arrival, `.light` when dragged back |
| Cells of a list, UIKit | `collectionView.kite(cell, at: indexPath)` | `.steady` | None |
| Press on a cell or button, UIKit | `cell.kitePress()` | `.breeze`, `.gust` back | None |
| Menu, tooltip | `.kite(appear: .fade)` | `.breeze` | None |
| Bottom card, receipt | `.kite(appear: .rise, drag: .down)` | `.steady` | `.soft` on arrival |
| Card or photo to its page | `kiteZoom` | `.steady` | `.soft` |
| Mini player to full player | `KiteMorph` with `travel` | `.steady` | `.rigid` halfway through a drag |
| Side menu | `KiteDrawer`, rows with `kiteFollows(timing: .step(i))` | `.steady` | `.rigid` halfway through a drag |
| Sheet over a map | `KiteSheet` | `.steady` | `.rigid` halfway through a drag |
| Search bar that grows into a page | `KiteFloatingSheet` | `.steady` | `.rigid` each time a drag passes to another stop |
| Header, title or button that changes on scroll | `kiteScroll` with `kiteFollows` | None, it follows the finger | None |
| Chat bubble | `.kite(appear: .rise.pace(.gust))` | `.gust` | None |
| Waiting for a person or an AI reply | `TypingDots`, then `TypewriterText` | Built in | None |
| Loading content | `.shimmer()` | Built in | None |
| Price, score, counter | `RollingNumber` | Built in | `.light` if the user changed it |
| Like, goal reached | `withAnimation(.kite(.swoop))` | `.swoop` | `.success` |
| Background, colour theme | `withAnimation(.kite(.drift))` | `.drift` | None |

Four rules of thumb:

- **Large things do not bounce.** Keep `.gust` and `.swoop` for things smaller than half the screen.
- **What people see often should be quick.** Save `.swoop` for rare moments.
- **Things leave the way they came.** If it rose from below, let it be dragged down.
- **One haptic per event,** at the moment something lands or a drag crosses its limit.

## Keep it fast

At 120 Hz a frame has 8.3 ms. Kitestring lays content out once and then only moves,
scales and fades it. `kiteZoom` also builds the page before the picture starts to move,
so a heavy page does not cost frames during the motion. What you put inside still matters:

| Costs a lot | Lighter choice |
|---|---|
| `backdrop: .blurred` over a long or busy screen | `.dimmed` or `.cleared` |
| Loading data or decoding a photo while the page opens | Show `TypingDots` or a shimmer first, and decode the photo before |
| Animating `frame`, `padding` or font size on every frame | `.kite`, `kiteID` or `scaleEffect` |
| Reading `kiteProgress` high up in a page | Read it in the smallest view that needs it, or use `kiteFollows` |
| `shimmer()` on every row | One `shimmer()` on their container |
| Large shadows on many moving views | One shadow on the container |

## Drag to dismiss

```swift
CardView().kite(isShown: $isShown, drag: .down, haptics: true)   // SwiftUI
card.kite(drag: .down, haptics: true)                            // UIKit
```

Every motion can be interrupted. Reverse it halfway or catch the view while it moves,
and it continues from where it is. Let go, and it keeps your finger's speed.

## Present a popup in UIKit

A floating popup that can be dragged away, which UIKit has no presentation style for:

```swift
popup.preferredContentSize = CGSize(width: 320, height: 0)   // 0: its constraints decide
present(popup, kite: .rise, drag: .down)

popup.dismiss(animated: true)                                // close it as you always do
```

A tap beside it closes it too, unless `isModalInPresentation` is set.

## Lists, zooms and sheets in UIKit

Keep Apple's collection view, zoom and sheet. Kitestring adds what they leave out:

| | Apple does | Kitestring adds |
| --- | --- | --- |
| A cell opens a page | the zoom, and dragging back (iOS 18) | haptics, and a simpler version for iOS 16 and 17 |
| The parts of that page | – | they arrive one after the other |
| Cells | insert, delete, reorder | they arrive one after the other as you scroll, and give under the finger |
| A sheet | detents, grabber, dragging | progress on every frame, and a haptic half way |

```swift
// Cells arrive once per place. Fast scrolling leaves them alone.
func collectionView(_ view: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
    view.kite(cell, at: indexPath)
}

cell.kitePress()                                             // once, when the cell is made; buttons too

// The cell is looked up again on the way back, so reuse is not a problem.
present(page, kiteFrom: collectionView.cellForItem(at: indexPath), haptics: true)
navigationController?.pushViewController(page, kiteFrom: collectionView.cellForItem(at: indexPath))

// In the page's viewWillAppear:
[titleLabel, textLabel, button].kite()

// Your own sheet, set up as always:
page.sheetPresentationController?.kiteFollow(from: 0.5, to: 0.9) { progress in
    page.picture.alpha = progress
}
```

`from` and `to` are how much of the screen's height the sheet covers. On iOS 16 and 17,
`present(_:kiteFrom:)` grows and fades the whole page, without matching the cell's picture,
and `pushViewController(_:kiteFrom:)` is a normal push.

## Turn one view into another

Give the same `kiteID` to elements on both sides. Position, size, corner radius, colour
and font change together; elements without a partner fade.

```swift
KiteMorph(isOpen: $isOpen, travel: 520) {
    HStack {
        Image("cover").resizable().kiteID("cover", surface: KiteSurface(radius: 9)).frame(width: 46, height: 46)
        Text(title).font(.headline).kiteID("title")
    }
    .kiteBackground("card", KiteSurface(.black, radius: 20))
} to: {
    VStack {
        Image("cover").resizable().kiteID("cover", surface: KiteSurface(radius: 28)).aspectRatio(1, contentMode: .fit)
        Text(title).font(.largeTitle).kiteID("title")
    }
    .kiteBackground("card", KiteSurface(.black, radius: 44))
}
```

```swift
// UIKit
mini.titleLabel.kiteID = "title"
full.titleLabel.kiteID = "title"

let morph = KiteMorphView(from: mini, to: full)
morph.travel = 520            // follow the finger
morph.open()                  // or animate
morph.timing["title"] = KiteTiming(from: 0.2, curve: .easeOut)
```

## Open a card into its page

Mark the picture, and say which page it opens. The page grows out of it, can be pulled
down to close, and returns to the same place.

```swift
@State private var selected: Photo?

ScrollView {
    ForEach(photos) { photo in
        Thumbnail(photo)
            .kiteSource(photo.id, radius: 18)
            .onTapGesture { selected = photo }
    }
}
.kiteZoom(item: $selected, backdrop: .blurred) { photo in   // or .dimmed, .cleared
    PhotoPage(photo)
}
```

Apply `kiteZoom` to the view that fills the screen. Keep the navigation bar as it is while the
page opens: showing or hiding it changes the safe area, and the content behind jumps. Leave the
status bar alone too: hiding it as a motion starts can hold the screen for a moment. Scroll views inside the page keep
working: pulling down only closes the page when they are at the top.

## A drawer and a sheet

These three hold the whole screen. Use them when no system component does what you need;
for a normal sheet, keep `.sheet` with `presentationDetents`.

```swift
KiteDrawer(isOpen: $isOpen) {
    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
        MenuRow(item).kiteFollows(.fade, timing: .step(index))   // one by one
    }
} page: {
    Inbox()
}

KiteSheet(isRaised: $isRaised, top: 90, peek: 110) {
    MapView()
    SearchBar().kiteFollows(reversed: true)                      // only while lowered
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
    Places().kiteFollows(.fade, timing: KiteTiming(from: 0, to: 0.3))
}
```

Progress is spread evenly over the stops, so with three of them the middle one is always 0.5.
If a tap also opens the keyboard, set `stop` first and focus the field about 0.35 s later:
loading the keyboard for the first time can hold the main thread.

`kiteFollows` ties any view to the progress of the zoom, drawer or sheet around it.
For your own effects, read the same number with `@Environment(\.kiteProgress)`.

`kiteZoom`, `KiteDrawer`, `KiteSheet`, `KiteFloatingSheet` and `kiteFollows` are SwiftUI only for now.

## Text effects

```swift
TypingDots()                                   // someone is typing
TypewriterText(reply)                          // letter by letter, also for streamed text
RollingNumber(price, format: .currency(code: "USD"))
Text("Thinking").shimmer()
```

In UIKit, wrap any of them: `KiteHostView(TypingDots())`.

## Follow the finger

Put `kiteScroll` on a `ScrollView` or `List`, and `kiteFollows` on what should move with it,
toolbar items included. Each view can take its own part of the way:

```swift
List { … }
    .safeAreaInset(edge: .bottom) {
        BuyButton().kiteFollows(.rise, timing: KiteTiming(from: 0.6))
    }
    .kiteScroll(from: 0, to: 330)
```

In UIKit it works beside your own delegate:

```swift
tableView.kiteScroll(from: 0, to: 150) { [weak self] progress in
    self?.header.alpha = 1 - progress
}
```

For anything else, give a start and an end, and get progress from 0 to 1:

```swift
let p = pull(scrollY, from: 0, to: 120)
header.alpha = 1 - p

let soft = pull(scrollY, from: 0, to: 120, curve: .easeOut)
```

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
| The other paces and the component guide | Our own recommendations, in line with the guidelines above |

When Reduce Motion is on, presets become fades and `KiteMorph` cross-fades in place.
In UIKit, `kite` controls the view's `alpha`, `transform` and `isHidden`.

## Example

Open `Example/KitestringExample.xcodeproj`. Listing, Basket (SwiftUI), Parcels and Gallery (UIKit) are
standard screens. The wind button in each lists the lines that were added, and turns them off to compare.

Launch arguments for measuring:

- `-FrameMeter YES` logs frame times, and every turn that needs more than 8.3 ms.
- `-Rehearse stays` (or `posters`, `player`, `clubs`, `island`, `nearby`) opens and closes a screen by itself.
- `-Pause 0.12` reverses each motion before it ends. `-Slow YES` lets you catch it by hand.

Measure a Release build on a real iPhone. The simulator only runs at 60 Hz.

Photos in the example app are from Unsplash. [PHOTOS.md](Example/PHOTOS.md) names every photographer.
