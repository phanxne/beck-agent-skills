# Working in the simulator

A **round** is one look at pictures followed by changes, however many builds or screens
it took.

## Tapping through

Use the simulator tool the session has. Tapping by accessibility label is more
reliable than by position, and proves that the control has a label.

- If a tap by position is refused, take a screenshot with the same tool and send the tap
  again; some tools require a current picture first. If it is still refused, stop.
- Then open each state with `-look`, and call the same functions the buttons call
  from there. Say clearly that touch itself is untested.
- Wait a moment between moving the focus and typing, or the first letters can be lost.
  If that also happens to a person typing quickly, it is a fault in the app.

## Motion

Stills do not show overlaps, flashes or clipped parts halfway through. Start the
animation from code after a delay (a `-look` state works), record it and look at frames:

```bash
xcrun simctl io <id> recordVideo --codec h264 --force <dir>/clip.mov & rec=$!
sleep 1; xcrun simctl launch --terminate-running-process <id> <bundle id> -look returning
sleep 5; kill -INT $rec; wait $rec
swift -suppress-warnings <skill>/scripts/sheet.swift <dir>/strip.png <dir>/clip.mov 2.0 2.8 8
```

The last line puts 8 frames between 2.0 and 2.8 seconds next to each other. Take a
coarse strip of the whole clip first to find the moment. An end past the last frame is cut
back, and the length is printed. You can also record while tapping, with no extra code.

## Things that go wrong

- **Text under the clock.** With a hidden navigation bar, content scrolls under the
  status bar and collides with it. Cover that strip with the ground color or a fade.
- **Lost drags.** `onEnded` is not called when the system cancels a drag. Keep the
  live offset in `@GestureState`, which resets by itself.
- **Drags against scrolling.** Give a custom drag a minimum distance and one axis. From
  iOS 18 the zoom navigation transition adds a swipe down to go back, so do not combine
  it with a vertical drag.
- **Dates that disagree.** `.formatted()` follows the app's languages and the system date
  picker follows the region. Build one locale from both, set it on the root view with
  `.environment(\.locale, .reader)`, and pass it to every formatter with `.locale(.reader)`:

  ```swift
  extension Locale {
      static let reader: Locale = {
          let now = Locale.current
          guard let language = now.language.languageCode?.identifier,
                let region = now.region?.identifier else { return now }
          return Locale(identifier: "\(language)_\(region)")
      }()
  }
  ```
- **Dark parts vanish in dark mode.** Black lines and pins need a light version.

## Drawing a set of shapes

Draw every shape in the same 100 by 100 box with the same stroke width and a similar
amount of ink. System symbols can supply many of them; draw the ones that are missing
or weak. For a silhouette, stroke and fill the same path in one color, so thin parts
survive. Look at the whole set together at its smallest size before using it.

Shapes made with masks or image work are slow the first time. Prepare them in the
background and keep the result, and check that sheets still open at once.
