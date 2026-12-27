# Kitestring

Your finger holds the string. Your views fly.

<img src="docs/kitestring.gif" width="300" alt="A card and a poster growing into their pages and returning to their places">

Scroll-driven progress and polished, interruptible motion for SwiftUI and UIKit. iOS 16+.

## Show and hide in one line

```swift
import Kitestring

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
| Menu, tooltip | `.kite(appear: .fade)` | `.breeze` | None |
| Bottom card, receipt | `.kite(appear: .rise, drag: .down)` | `.steady` | `.soft` on arrival |
| Card or photo to its page | `kiteZoom` | `.steady` | `.soft` |
| Mini player to full player | `KiteMorph` with `travel` | `.steady` | `.rigid` halfway through a drag |
| Side menu | `KiteDrawer`, rows with `kiteFollows(timing: .step(i))` | `.steady` | `.rigid` halfway through a drag |
| Sheet over a map | `KiteSheet` | `.steady` | `.rigid` halfway through a drag |
| Header that folds on scroll | `pull(scrollY, from:, to:)` | None, it follows the finger | None |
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
page opens: showing or hiding it changes the safe area, and the content behind jumps. Scroll views inside the page keep
working: pulling down only closes the page when they are at the top.

## A drawer and a sheet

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

`kiteFollows` ties any view to the progress of the zoom, drawer or sheet around it.
For your own effects, read the same number with `@Environment(\.kiteProgress)`.

`kiteZoom`, `KiteDrawer`, `KiteSheet` and `kiteFollows` are SwiftUI only for now.

## Text effects

```swift
TypingDots()                                   // someone is typing
TypewriterText(reply)                          // letter by letter, also for streamed text
RollingNumber(price, format: .currency(code: "USD"))
Text("Thinking").shimmer()
```

In UIKit, wrap any of them: `KiteHostView(TypingDots())`.

## Follow the finger

Give a start and an end, get progress from 0 to 1.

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

Open `Example/KitestringExample.xcodeproj`. Launch arguments for measuring:

- `-FrameMeter YES` logs frame times, and every turn that needs more than 8.3 ms.
- `-Rehearse stays` (or `posters`, `clubs`, `island`) opens and closes a screen by itself.
- `-Pause 0.12` reverses each motion before it ends. `-Slow YES` lets you catch it by hand.

Measure a Release build on a real iPhone. The simulator only runs at 60 Hz.
