import SwiftUI

struct AddScreen: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    enum Field { case title, author, pages, page }
    @State private var title = ""
    @State private var author = ""
    @State private var pages = ""
    @State private var page = ""
    @State private var spray = Spray.violet
    @FocusState private var focus: Field?

    private var total: Int { Int(pages) ?? 0 }
    private var at: Int { Int(page) ?? 0 }
    private var problem: String? {
        if total > 0 && at >= total { return "The page has to be before the last one, \(total)." }
        return nil
    }
    private var ready: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && total > 0 && at < total }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Gap.l) {
                    BookEdge(read: Double(min(at, max(total, 1))), pages: Double(total > 0 ? total : 300), spray: spray,
                             shut: at > 0 && at < total ? 0 : -1, lift: focus == nil ? 1.5 : 0.75)
                        .frame(height: focus == nil ? 160 : 86)
                        .animation(Move.pages, value: [total, at])
                        .animation(Move.small, value: spray)
                        .animation(Move.small, value: focus == nil)
                    field("Title", $title, .title, next: .author)
                    field("Author", $author, .author, next: .pages)
                    HStack(alignment: .top, spacing: Gap.m) {
                        field("Pages in the book", $pages, .pages, next: .page, digits: true)
                        field("Page you are on", $page, .page, next: nil, digits: true, hint: "0")
                    }
                    if let problem { Text(problem).font(.plain) }
                    colors
                }
                .padding(.horizontal, Gap.side).padding(.bottom, Gap.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // Out of the way while typing, so all four fields stay in view.
                if focus == nil {
                    Button("Add book", action: save).buttonStyle(MainButton()).disabled(!ready)
                        .padding(.horizontal, Gap.side).padding(.vertical, Gap.s)
                        .background(Tone.ground)
                }
            }
            .foregroundStyle(Tone.ink)
            .background(Tone.ground)
            .navigationTitle("Add a book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Tone.ground, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    if focus == .pages || focus == .page {
                        Spacer()
                        Button(focus == .pages ? "Next" : "Done") { focus = focus == .pages ? .page : nil }.fontWeight(.semibold)
                    }
                }
            }
        }
        .tint(Tone.ink)
        .presentationBackground(Tone.ground)
        .interactiveDismissDisabled(!title.isEmpty)
    }

    private func field(_ name: String, _ text: Binding<String>, _ me: Field, next: Field?, digits: Bool = false, hint: String = "") -> some View {
        VStack(alignment: .leading, spacing: Gap.xs) {
            Text(name).font(.plain).foregroundStyle(Tone.quiet).accessibilityHidden(true)
            TextField("", text: text, prompt: Text(hint).foregroundStyle(Tone.quiet))
                .font(me == .title ? .name : .strong)
                .keyboardType(digits ? .numberPad : .default)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focus, equals: me)
                .onSubmit { focus = next }
                .accessibilityLabel(name)
                .padding(.horizontal, Gap.m)
                .frame(minHeight: 48)
                .background(Tone.surface, in: .rect(cornerRadius: Corner.field, style: .continuous))
                .contentShape(.rect)
                .onTapGesture { focus = me }
                .onChange(of: text.wrappedValue) { _, new in
                    if digits { let clean = String(new.filter(\.isNumber).prefix(4)); if clean != new { text.wrappedValue = clean } }
                }
        }
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: Gap.xs) {
            Text("Color of the cover").font(.plain).foregroundStyle(Tone.quiet)
            HStack(spacing: 0) {
                ForEach(Spray.allCases) { one in
                    Button { spray = one } label: {
                        BookEdge(read: 200, pages: 200, spray: one, shut: 1, lift: 1, span: 0.9)
                            .frame(width: 38, height: 14)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(one == spray ? Tone.surface : .clear, in: .rect(cornerRadius: Corner.field, style: .continuous))
                            .contentShape(.rect)
                    }
                    .buttonStyle(PressDown())
                    .accessibilityLabel(one.name)
                    .accessibilityAddTraits(one == spray ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: spray)
    }

    private func save() {
        library.add(Book(title: title.trimmingCharacters(in: .whitespaces), author: author.trimmingCharacters(in: .whitespaces),
                         pages: total, spray: spray, start: at))
        dismiss()
    }
}
