import SwiftUI

struct RootView: View {
    @State private var library: Library
    @State private var path: [Book.ID] = []
    @State private var logging: Book?
    @State private var adding = false

    init() {
        // "-empty YES" starts without any books.
        _library = State(initialValue: UserDefaults.standard.bool(forKey: "empty") ? Library([]) : .sample)
    }

    var body: some View {
        NavigationStack(path: $path) {
            MainScreen(log: { logging = $0 }, add: { adding = true })
                .navigationDestination(for: Book.ID.self) { id in
                    BookScreen(id: id, log: { logging = $0 }, leave: { path = [] })
                }
        }
        .tint(Tone.ink)
        .overlay(alignment: .bottom) {
            UndoNote().padding(.bottom, Gap.s)
        }
        .sheet(item: $logging) { book in LogScreen(book: book, done: { path = [] }) }
        .sheet(isPresented: $adding) { AddScreen() }
        .environment(library)
        .environment(\.locale, .reader)
    }
}

/// What just happened, with a way back. Leaves by itself.
struct UndoNote: View {
    @Environment(Library.self) private var library
    var body: some View {
        ZStack {
            if let message = library.message {
                HStack(spacing: Gap.l) {
                    Text(message).font(.plain).lineLimit(2)
                    Spacer(minLength: 0)
                    Button { withAnimation(Move.pages) { library.undo() } } label: {
                        Text("Undo").font(.strong).frame(minWidth: 52, minHeight: 44).contentShape(.rect)
                    }
                }
                .foregroundStyle(Tone.onInk)
                .frame(minHeight: 46)
                .padding(.leading, Gap.l).padding(.trailing, Gap.s).padding(.vertical, Gap.xs)
                .background(Tone.ink, in: .rect(cornerRadius: Corner.button, style: .continuous))
                .padding(.horizontal, Gap.side)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: message) {
                    try? await Task.sleep(for: .seconds(6))
                    if !Task.isCancelled { library.message = nil }
                }
            }
        }
        .animation(Move.small, value: library.message)
    }
}

struct MainScreen: View {
    @Environment(Library.self) private var library
    @Environment(\.dynamicTypeSize) private var type
    var log: (Book) -> Void
    var add: () -> Void

    var body: some View {
        let open = library.open
        GeometryReader { area in
            let width = area.size.width - Gap.side * 2
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let first = open.first {
                        Current(book: first, width: width, log: { log(first) })
                            .id(first.id)
                            .transition(.opacity)
                        others(Array(open.dropFirst()), width: width).padding(.top, 40)
                    } else {
                        Nothing(width: width, add: add)
                    }
                    if !library.finished.isEmpty {
                        Pile(books: library.finished, width: width * 0.4).padding(.top, 40)
                    }
                }
                .padding(.horizontal, Gap.side)
                .padding(.bottom, 40)
                .animation(Move.pages, value: library.books)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Text(open.isEmpty ? "" : open.count == 1 ? "1 book open" : "\(open.count) books open")
                    .font(.strong)
                    .contentTransition(.numericText())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if !open.isEmpty {
                    Button("Add a book", systemImage: "plus", action: add)
                        .labelStyle(.iconOnly)
                        .font(.system(.title3, weight: .semibold))
                        .frame(width: 44, height: 44, alignment: .trailing)
                        .contentShape(.rect)
                }
            }
            .frame(minHeight: 44)
            .padding(.horizontal, Gap.side)
            .background(Tone.ground)
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [Tone.ground, Tone.ground.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: Gap.l).offset(y: Gap.l).allowsHitTesting(false)
            }
        }
        .foregroundStyle(Tone.ink)
        .background(Tone.ground)
        .navigationTitle("Books")
        .toolbar(.hidden, for: .navigationBar)
    }

    private func others(_ books: [Book], width: CGFloat) -> some View {
        let large = type.isAccessibilitySize
        let columns = Array(repeating: GridItem(.flexible(), spacing: Gap.xl, alignment: .top), count: large ? 1 : 2)
        return LazyVGrid(columns: columns, alignment: .leading, spacing: Gap.xxl) {
            ForEach(books) { book in
                NavigationLink(value: book.id) {
                    VStack(alignment: .leading, spacing: Gap.xs) {
                        BookEdge(book, lift: large ? 0.8 : 1.15)
                            .frame(height: large ? 120 : 64)
                            .padding(.bottom, Gap.s)
                        Text(book.title).font(.name).lineLimit(large ? 5 : 3)
                        Text("\(book.left) left").font(.plain).monospacedDigit().foregroundStyle(Tone.quiet)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(PressDown())
                .contextMenu { Button("Log reading", systemImage: "book") { log(book) } }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(book.title), \(book.left) of \(book.pages) pages left")
                .accessibilityAddTraits(.isButton)
            }
        }
    }
}

/// The book read last, ready to go on.
struct Current: View {
    var book: Book
    var width: CGFloat
    var log: () -> Void
    private var lift: Double { BookEdge.fit(book.pages, lift: 1.3, tallest: 230) }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: book.id) {
                VStack(alignment: .leading, spacing: 0) {
                    BookEdge(book, lift: lift)
                        .frame(height: BookEdge.height(book, width: width, lift: lift))
                        .padding(.top, Gap.xl)
                    ReadAndLeft(book: book).padding(.top, Gap.xs)
                    Text(book.title).font(.heading).tracking(-0.5)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Gap.s)
                    Text(book.outlook).font(.plain).foregroundStyle(Tone.quiet).padding(.top, Gap.xs)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(PressDown())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(book.title), \(book.page) pages read, \(book.left) left. \(book.outlook)")
            .accessibilityAddTraits(.isButton)
            Button("Log reading", action: log).buttonStyle(MainButton()).padding(.top, Gap.l)
        }
    }
}

/// Each number stands under the pages it counts.
struct ReadAndLeft: View {
    var book: Book
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Gap.xs) {
            if book.page > 0 {
                Text("\(book.page)").font(.heading).foregroundStyle(book.spray.text)
                Text("read").font(.strong).foregroundStyle(book.spray.text)
            }
            Spacer(minLength: Gap.s)
            Text("\(book.left)").font(.number).tracking(-2)
            Text("left").font(.strong)
        }
        .monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.5)
        .contentTransition(.numericText())
    }
}

/// Finished books, shut and lying on each other.
struct Pile: View {
    var books: [Book]
    var width: CGFloat
    var body: some View {
        VStack(alignment: .leading, spacing: Gap.l) {
            Text("\(books.count) finished").font(.strong).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(books.enumerated()), id: \.element.id) { i, book in
                    NavigationLink(value: book.id) {
                        HStack(spacing: Gap.l) {
                            BookEdge(book, lift: 0.42, span: 0.96)
                                .frame(width: width, height: BookEdge.thickness(Double(book.pages), width: width * 1.92, lift: 0.42) + 7)
                                .offset(x: [0, 5, -2][i % 3])
                            Text(book.title).font(.name).lineLimit(1).minimumScaleFactor(0.85)
                            Spacer(minLength: 0)
                        }
                    }
                    .buttonStyle(PressDown())
                    .accessibilityLabel("\(book.title), finished")
                }
            }
        }
    }
}

struct Nothing: View {
    @Environment(Library.self) private var library
    var width: CGFloat
    var add: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BookEdge(read: 0, pages: 420, spray: .red, lift: 0.95)
                .frame(height: 120)
                .padding(.top, 96)
            Text("No book open").font(.heading).tracking(-0.5).padding(.top, Gap.xxl)
            Text("Add the one you are reading. Every page you read moves to the left and takes the color of the cover.")
                .font(.plain).foregroundStyle(Tone.quiet).padding(.top, Gap.s)
            Button("Add a book", action: add).buttonStyle(MainButton()).padding(.top, Gap.xl)
        }
    }
}
