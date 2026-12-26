# Choosing a direction

## Look at these first

Three pairs of apps were built from the same request and shown to a person who did not
know how they were made. These pictures show what was chosen; the reasons are our
reading of it. They are for judging, not for copying: another app needs its own idea.

**`assets/examples/pockets.jpg`, chosen.** Keeps track of things lent to friends. A
lent thing is a hole in its own shape; red is late, yellow is out, dark is home.

- One device says everything: which thing, that it is gone, and whether it is late.
- The ground is quiet, so the holes are the strongest thing on the screen. Every
  strong color means something.
- Late things get a full row and a button, the rest half a row. Size is priority.
- Names sit next to the shapes on the ground, with no card, badge or icon around them.
- The same shape is large on the detail screen, the picker when adding, and filled
  when nothing is out.

**`assets/examples/crowded.jpg`, not chosen.** The same app as a pegboard with outlines,
pins, strings and paper tags.

- Four devices do the work of one, and three of them are scenery.
- The thing itself is green on green. The tag shouts, and hides what it describes.
- Strings cross the drawings; dots run behind everything.
- The add screen brings in small full-color pictures, a second style.

**`assets/examples/owed.jpg`, chosen.** Shows sleep owed. The bags under the eyes are the
number, one line for each hour, and the whole screen is the color of the state. It was
chosen over a detailed 3D pile of stones on a pillow, which was richer but slower to
read.

**`assets/examples/books.jpg`, chosen.** Shows how far along you are in each book. Every book
lies open: read pages pile up on the left in the color of its cover, the rest is white.
Each layer is one sitting. The same drawing turns pages when logging and shuts at the end.

**`assets/examples/covers.jpg`, not chosen.** The same app with illustrated covers above a
page edge and a ribbon. Good work and closer than the other pairs, but each book is shown
twice, as a cover and as a bar, and the covers win over the progress.

## What to take from them

1. **The picture is the data, not a scene around the data.** Take the one property of
   the idea that carries meaning and leave the rest of the scene behind: the hole, not
   the pegboard; the tired eyes, not the bedroom. If a part would stay the same when
   the data changes, it is scenery. Remove it.
2. **One device.** If it takes two things to tell the story, find a better one.
3. **Quiet where nothing is said.** One plain ground. Strong color only where there is
   something to know, or as the ground itself when the whole screen has one state.
4. **Nothing sits on top of what has to be read.** Not labels on drawings, not drawings
   behind text, not patterns behind either.
5. **Large, simple, solid.** Shapes recognizable as silhouettes at thumbnail size.
   Depth and texture are fine when slight. They cannot rescue a weak shape.
6. **Type does real work.** The name, number or sentence people came for is heavy and
   large, and what supports it is clearly smaller.

## Ways in

Start from the main fact and find a way to show it that only this app would use:

- **Shape:** the thing itself, present, missing, filled or worn.
- **Expression:** a face, posture or weather that shows how things stand.
- **Instrument:** a scale, timeline or map so well made that reading it is a pleasure.
- **Type:** the number or sentence is the design, in a face with character.
- **Content:** the user's photos, music or words fill the screen and the rest steps back.

Try at least two different ways among the three sketches, and make one of them type or
an instrument. An idea without any illustration often wins for tools used every day.

Skip the first picture that comes to mind for the category, such as a piggy bank or a
brain. Everybody else had it too. If a drawing counts something, decide what one piece
is worth and the most you will show, usually 7 to 12, and check zero and ten times
normal.

## Color, type and gesture

- Take colors from the subject, then cut the list until each one has a meaning.
- SF is a good default. Its expanded, compressed, rounded and serif forms give
  character without a font file, often on the title and names alone. Two faces at most.
- iOS also ships faces with character, such as Superclarendon, Rockwell, Futura, Didot,
  Baskerville, American Typewriter and Avenir Next Condensed. A wrong name silently falls
  back to SF, so check that `UIFont(name:size:)` is not nil.
- One signature gesture at most, matching its consequence: turn to tune, hold to
  confirm, slide to commit, drag to give. Everything else is a tap. A plain button does
  the same job, and destructive actions have undo.

## Compare the sketches

Put the pictures side by side, small. For each one ask:

| Question | It fails when |
|---|---|
| What is this app about, without reading? | It needs its caption |
| What stands out most? | It is not the main fact |
| How many kinds of thing are drawn? | More than one, not counting text and buttons |
| What stays if you delete everything that never changes with the data? | Little of the picture is left |
| Does it still work with another app's name on it? | Yes: it is generic |
| Would it work on the detail, add and empty screens too? | You cannot say how |

Simpler wins a tie. Do not combine two sketches; that is how four devices end up on
one screen.

## Words

Say what is true, the way a sharp friend would: "6 things out", "Theo has had it for
34 days". Buttons name the real action: "Ask for it", "Got it back". Never joke about
money lost, health or errors.
