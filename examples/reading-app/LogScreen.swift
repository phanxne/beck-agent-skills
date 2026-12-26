import SwiftUI

struct LogScreen: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    var book: Book
    var done: () -> Void

    @State private var page: Int
    @State private var typed: String
    @State private var date = Date.now
    @State private var leaf: Double?
    @State private var dragFrom: Int?
    @State private var shut = 0.0
    @State private var finished = false
    @FocusState private var typing: Bool

    init(book: Book, done: @escaping () -> Void) {
        self.book = book
        self.done = done
        _page = State(initialValue: book.page)
        _typed = State(initialValue: "\(book.page)")
    }

    private var new: Int { page - book.page }
    private var ends: Bool { page >= book.pages }
    private var lift: Double { BookEdge.fit(book.pages, lift: 1.9, tallest: 195) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    drawing
                    if finished {
                        // The old controls are gone before the words arrive.
                        ending.transition(.opacity.animation(.easeOut(duration: 0.35).delay(still ? 0 : 0.45)))
                    } else {
                        entry.transition(.asymmetric(insertion: .identity, removal: .opacity.animation(.easeOut(duration: 0.15))))
                    }
                }
                .padding(.horizontal, Gap.side)
                .padding(.bottom, Gap.l)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(action: finished ? close : save) {
                    Text(finished ? "Put it on the pile" : label).contentTransition(.numericText())
                }
                .buttonStyle(MainButton())
                .disabled(!finished && new <= 0)
                .padding(.horizontal, Gap.side).padding(.vertical, Gap.s)
                .background(Tone.ground)
            }
            .foregroundStyle(Tone.ink)
            .background(Tone.ground)
            .navigationTitle(finished ? "" : book.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Tone.ground, for: .navigationBar)
            .toolbar {
                if !finished { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { typing = false }.fontWeight(.semibold) }
            }
        }
        .tint(Tone.ink)
        .presentationBackground(Tone.ground)
        .sensoryFeedback(.selection, trigger: page / 5)
        .sensoryFeedback(.success, trigger: finished)
    }

    private var label: String {
        if ends && new > 0 { return "Finish the book" }
        return new > 0 ? "Log \(new) \(new == 1 ? "page" : "pages")" : "Log reading"
    }

    private var drawing: some View {
        BookEdge(read: Double(page), pages: Double(book.pages), spray: book.spray,
                 marks: [book.start] + book.sittings.map(\.to), pace: book.pace,
                 shut: finished ? shut : (page == 0 ? -1 : 0),
                 lit: new > 0 && !finished ? Double(book.page)...Double(max(page, book.page)) : nil,
                 leaf: leaf, lift: finished ? 0.9 : lift, span: finished ? 0.97 : 0.5)
            .frame(height: BookEdge.thickness(Double(book.pages), width: 345, lift: lift) * 1.13 + 16)
            // Room for the cover to swing over.
            .padding(.top, finished ? 130 : 0)
            .animation(dragFrom == nil && !still ? Move.pages : nil, value: page)
            .contentShape(.rect)
            .gesture(turn, including: finished ? .none : .all)
            .accessibilityElement()
            .accessibilityLabel("Pages")
            .accessibilityValue("Page \(page) of \(book.pages)")
            .accessibilityAdjustableAction { set(page + ($0 == .increment ? 5 : -5)) }
            .accessibilityHidden(finished)
    }

    /// The page under the finger turns with it. One sweep across is about 40 pages.
    private var turn: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                if dragFrom == nil {
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    dragFrom = page
                    typing = false
                }
                leaf = 1 - value.location.x / 345
                set((dragFrom ?? page) - Int(value.translation.width / 8))
            }
            .onEnded { _ in dragFrom = nil; leaf = nil }
    }

    private var entry: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(note).font(.plain).foregroundStyle(Tone.quiet)
                .frame(maxWidth: .infinity).multilineTextAlignment(.center).padding(.top, Gap.m)
            Text("I am on page").font(.strong).frame(maxWidth: .infinity).padding(.top, Gap.xl).accessibilityHidden(true)
            HStack(spacing: Gap.s) {
                step(-1, "minus", "One page back")
                VStack(spacing: 0) {
                    TextField("", text: $typed)
                        .font(.number).monospacedDigit().tracking(-2)
                        .multilineTextAlignment(.center)
                        .keyboardType(.numberPad)
                        .focused($typing)
                        .minimumScaleFactor(0.5)
                        .accessibilityLabel("Page you are on")
                        .onChange(of: typed) { _, text in
                            guard typing else { return }
                            let clean = String(text.filter(\.isNumber).prefix(5))
                            if clean != text { typed = clean }
                            if let n = Int(clean) { page = min(max(n, book.page), book.pages) }
                        }
                        .onChange(of: typing) { _, on in typed = on ? "" : "\(page)" }
                    Text("of \(book.pages) pages").font(.plain).foregroundStyle(Tone.quiet)
                }
                step(1, "plus", "One page on")
            }
            HStack(spacing: Gap.s) {
                ForEach([10, 25, 50], id: \.self) { n in
                    Button("+\(n)") { set(page + n) }.buttonStyle(SoftButton()).disabled(page + n > book.pages)
                }
                Button("End") { set(book.pages) }.buttonStyle(SoftButton(chosen: ends)).accessibilityLabel("The last page")
            }
            .padding(.top, Gap.xl)
            DatePicker("Read on", selection: $date, in: (book.sittings.last?.date ?? .distantPast)...Date.now, displayedComponents: .date)
                .font(.plain)
                .padding(.top, Gap.xl)
        }
    }

    private var note: String {
        if typing, let n = Int(typed) {
            if n > book.pages { return "The book ends on page \(book.pages)." }
            if n < book.page { return "You were already on page \(book.page)." }
        }
        if ends { return "That was the last page." }
        guard new > 0 else { return "Swipe the book to turn its pages" }
        guard let count = book.sittingsLeft(from: page) else { return "\(book.pages - page) pages left" }
        return "\(book.pages - page) pages left, " + (count == 1 ? "one more sitting" : "about \(count) more sittings")
    }

    private func step(_ by: Int, _ symbol: String, _ name: String) -> some View {
        Button { set(page + by) } label: {
            Image(systemName: symbol).font(.system(.title3, weight: .semibold))
                .frame(width: 56, height: 56)
                .background(Tone.surface, in: .circle)
        }
        .buttonStyle(PressDown())
        .buttonRepeatBehavior(.enabled)
        .disabled(by < 0 ? new <= 0 : ends)
        .accessibilityLabel(name)
    }

    private var ending: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Finished").font(.number).tracking(-2).lineLimit(1).minimumScaleFactor(0.5).padding(.top, Gap.xl)
            Text(book.title).font(.heading).tracking(-0.5).padding(.top, Gap.s)
            Text("\(book.pages) pages in \(book.sittings.count + 1) sittings, starting \(book.added.long).")
                .font(.plain).foregroundStyle(Tone.quiet).padding(.top, Gap.s)
        }
    }

    private func set(_ n: Int) {
        let value = min(max(n, book.page), book.pages)
        guard value != page else { return }
        withAnimation(Move.small) { page = value }
        typed = "\(value)"
    }

    private func save() {
        typing = false
        let last = ends
        library.log(book.id, to: page, on: date)
        guard last else { dismiss(); return }
        withAnimation(still ? nil : Move.cover) { finished = true; shut = 1 }
    }

    private func close() { dismiss(); done() }
}
