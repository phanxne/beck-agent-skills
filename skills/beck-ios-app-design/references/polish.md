# Polish pass

Go through this with the app running. Fix as you go. Skip only what does not apply.

## Type

- At most three sizes on one screen, not counting system bars and button labels. Make the steps between them large: a
  weak difference looks like a mistake.
- Contrast through weight or width as well as size. Large type gets tighter
  tracking; small type never does.
- `.monospacedDigit()` on anything that changes or lines up in a column.
- Units smaller than their number: 6**h**, 72**kg**. Real minus signs, real
  apostrophes, and dates, currency and numbers from formatters, so they follow the
  user's region. Compare them with the system date picker on the same screen.
- No single word alone on a last line of a headline. Look at the longest real text.

## Space and alignment

- One left edge. Icons, labels, numbers and buttons share it or are clearly centered.
- Space inside a group is smaller than space around it, by about half.
- Align text by baseline and icons by eye. A play triangle needs a nudge right.
- Nested corners: inner radius = outer radius minus the padding between them.
- Let the content decide heights. Do not leave an unexplained hole or squeeze one end.
- Try removing each card, divider and background. Space alone often groups better.

## Color

- Greys carry a little of the main hue. Pure grey next to a strong color looks dirty.
- One accent that means "you can act here", not used for decoration.
- Text contrast 4.5 to 1, large text 3 to 1, on every state's background.
- Dark mode is designed, not inverted: surfaces get lighter as they come forward,
  strong colors get calmer, shadows mostly go.
- State is never told by color alone.

## Touch

- Targets at least 44 by 44 points, also when the icon is small.
- Everything pressable reacts on press, within a frame, not on release.
- Main actions within reach of a thumb. Destructive ones apart from them, with undo.
- Custom gestures also have a plain button, and do not fight scrolling or the back swipe.

## Motion

- Springs for what the finger moves. About 0.2 to 0.35 seconds for small changes and
  up to 0.5 for large ones. Only a rare big moment takes longer.
- Animations can be interrupted, and continue from where the thing is now.
- Things come from where they belong: a sheet from its button, a row from its place.
- Changing numbers use `.contentTransition(.numericText())`.
- Nothing moves without a reason, and nothing loops next to text being read.
- With Reduce Motion, replace movement by a fade.

## Haptics and sound

- `.selection` for steps on a dial or chart, `.impact` when something lands,
  `.success` once at the end of something that mattered. None on ordinary taps.
- Each haptic falls on the same frame as what it belongs to.

## Every state

Build and look at each one:

- **Empty:** says what will be here and offers the first step. Not a grey icon. Show the
  app's own drawing at zero, at its normal size, not a new or larger picture.
- **First use:** useful before any permission is asked. Ask at the moment of need and
  say why.
- **Loading:** show the layout with the content missing, or keep the old content.
  Nothing jumps when data arrives.
- **Error:** what happened, what still works, one way on. Never lose typed input.
- **Extremes:** zero, one, ten times normal, a very long name, no photo.
- **Success:** acknowledged once, then quiet.

## Words

- Say what is true in plain words: "Last night added 1h 50m", not "Sleep insights".
- Buttons name what happens: "Add night", not "Submit" or "Continue".
- One name per thing across the whole app. Sentence case. No exclamation marks.

## iOS manners

- System navigation, sheets with detents, menus, swipe actions, share sheet and
  pickers unless you have a better reason than looks.
- Content scrolls under bars but never collides with the clock, also when the
  navigation bar is hidden. The last row clears the home indicator.
- The keyboard fits the field, never covers it, and Return does the expected thing.
- A button pinned at the bottom rises with the keyboard and can cover the fields itself.
  Look with the keyboard up; scroll the field into view or unpin the button.
- An undo note sits just above a pinned button or bar without touching it, stays about five
  seconds, and goes when the next action starts.
- State survives leaving the app and coming back.

## Last checks

| Check | How |
|---|---|
| Small and large iPhone | An iPhone SE and a Pro Max simulator |
| Large text | `xcrun simctl ui <id> content_size accessibility-large`, back to `large` after |
| Dark mode | `xcrun simctl ui <id> appearance dark`, back to `light` after |
| VoiceOver | Read the accessibility tree: each element has a label, value and trait, in a sensible order |
| Reduce Motion | Simulator Settings, Accessibility, Motion; turn it off after |
| Mid-gesture | Preset the gesture's value to a half and take a picture |
| Animations | Record them and look at a strip of frames, see `simulator.md` |
| Every control | Tap and drag each one once, and look at the result |
