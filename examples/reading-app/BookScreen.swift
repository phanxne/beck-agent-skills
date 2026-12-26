import SwiftUI

struct BookScreen: View {
    @Environment(Library.self) private var library
    var id: Book.ID
    var log: (Book) -> Void
    var leave: () -> Void
    @State private var chosen: Sitting.ID?

    var body: some View {
        if let book = library.book(id) { content(book) } else { Tone.ground.ignoresSafeArea() }
    }

    private func content(_ book: Book) -> some View {
        let pick = book.sittings.first { $0.id == chosen }
        return GeometryReader { area in
            let width = area.size.width - Gap.side * 2
            let lift = book.finished ? 0.75 : BookEdge.fit(book.pages, lift: 1.7, tallest: 270)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    BookEdge(book, lift: lift, span: book.finished ? 0.97 : 0.5, lit: pick.map { Double($0.from)...Double($0.to) })
                        .frame(height: BookEdge.height(book, width: book.finished ? width * 1.94 : width, lift: lift))
                        .animation(Move.pages, value: book)
                        .padding(.top, Gap.l)
                    if !book.finished { ReadAndLeft(book: book).padding(.top, Gap.xs).animation(Move.pages, value: book) }
                    Text(book.title).font(.heading).tracking(-0.5)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, book.finished ? Gap.xl : Gap.s)
                        .accessibilityAddTraits(.isHeader)
                    if !book.author.isEmpty { Text(book.author).font(.plain).foregroundStyle(Tone.quiet).padding(.top, Gap.xs) }
                    Text(summary(book)).font(.plain).padding(.top, Gap.l)
                    if !book.sittings.isEmpty { sittings(book).padding(.top, Gap.xxl) }
                }
                .padding(.horizontal, Gap.side)
                .padding(.bottom, Gap.xl)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !book.finished {
                Button("Log reading") { log(book) }.buttonStyle(MainButton())
                    .padding(.horizontal, Gap.side).padding(.vertical, Gap.s)
                    .background(Tone.ground)
            }
        }
        .foregroundStyle(Tone.ink)
        .background(Tone.ground)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Tone.ground, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("More", systemImage: "ellipsis") {
                    if !book.sittings.isEmpty {
                        Button("Take back last sitting", systemImage: "arrow.uturn.backward") {
                            chosen = nil
                            library.dropLastSitting(id)
                        }
                    }
                    Button("Remove book", systemImage: "trash", role: .destructive) { leave(); library.remove(id) }
                }
            }
        }
    }

    private func summary(_ book: Book) -> String {
        if book.finished {
            guard let first = book.sittings.first, let last = book.sittings.last else { return "Finished." }
            let count = book.sittings.count
            return "\(book.pages) pages in \(count) \(count == 1 ? "sitting" : "sittings"), \(first.date.long) to \(last.date.long)."
        }
        guard let end = book.end else { return book.outlook }
        return "\(book.outlook). At this pace you finish around \(end.long)."
    }

    private func sittings(_ book: Book) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(book.sittings.count == 1 ? "1 sitting" : "\(book.sittings.count) sittings").font(.strong).accessibilityAddTraits(.isHeader)
                Spacer()
                if let pace = book.pace { Text("\(pace) pages each lately").font(.plain).foregroundStyle(Tone.quiet) }
            }
            .padding(.bottom, Gap.s)
            ForEach(book.sittings.reversed()) { sitting in
                let on = chosen == sitting.id
                Button { withAnimation(Move.small) { chosen = on ? nil : sitting.id } } label: {
                    HStack(spacing: Gap.m) {
                        Text(sitting.date.short)
                        Spacer()
                        Text("\(sitting.pages) pages").font(.strong).foregroundStyle(book.spray.text)
                    }
                    .font(.plain).monospacedDigit()
                    .frame(minHeight: 44)
                    .padding(.horizontal, Gap.m)
                    .background(on ? Tone.surface : .clear, in: .rect(cornerRadius: Corner.field, style: .continuous))
                    .padding(.horizontal, -Gap.m)
                    .contentShape(.rect)
                }
                .buttonStyle(PressDown())
                .accessibilityHint("Shows these pages in the book")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: chosen)
    }
}
