import SwiftUI
import Observation

struct Sitting: Identifiable, Hashable {
    let id = UUID()
    var date: Date
    var from: Int
    var to: Int
    var pages: Int { to - from }
}

struct Book: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var author: String
    var pages: Int
    var spray: Spray
    var start = 0
    var added = Date.now
    var sittings: [Sitting] = []

    var page: Int { sittings.last?.to ?? start }
    var left: Int { pages - page }
    var finished: Bool { left <= 0 }
    var touched: Date { max(sittings.last?.date ?? added, added) }

    /// Pages in a usual sitting, from the last five.
    var pace: Int? {
        let recent = sittings.suffix(5)
        guard !recent.isEmpty else { return nil }
        return max(1, Int((Double(recent.map(\.pages).reduce(0, +)) / Double(recent.count)).rounded()))
    }

    func sittingsLeft(from page: Int) -> Int? {
        pace.map { Int((Double(pages - page) / Double($0)).rounded(.up)) }
    }

    /// The day the book ends if reading goes on as in the last five sittings.
    var end: Date? {
        let recent = sittings.suffix(5)
        guard recent.count > 1, let first = recent.first, let last = recent.last, let count = sittingsLeft(from: page) else { return nil }
        let gap = max(1, last.date.timeIntervalSince(first.date) / 86400 / Double(recent.count - 1))
        return Calendar.current.date(byAdding: .day, value: Int((gap * Double(count)).rounded(.up)), to: .now)
    }

    var outlook: String {
        guard let count = sittingsLeft(from: page) else { return "Log a sitting to see how many are left." }
        return count == 1 ? "One more sitting" : "About \(count) more sittings"
    }
}

@Observable final class Library {
    var books: [Book]
    var message: String?
    @ObservationIgnored private var before: [Book]?

    init(_ books: [Book]) { self.books = books }

    var open: [Book] { books.filter { !$0.finished }.sorted { $0.touched > $1.touched } }
    var finished: [Book] { books.filter(\.finished).sorted { $0.touched > $1.touched } }
    func book(_ id: Book.ID) -> Book? { books.first { $0.id == id } }

    func log(_ id: Book.ID, to page: Int, on date: Date) {
        change(id, say: { $0.finished ? "\($0.title) finished" : "\($0.sittings.last?.pages ?? 0) pages logged" }) {
            $0.sittings.append(Sitting(date: date, from: $0.page, to: min(page, $0.pages)))
        }
    }

    func add(_ book: Book) { before = nil; message = nil; books.append(book) }

    func remove(_ id: Book.ID) {
        guard let book = book(id) else { return }
        before = books
        books.removeAll { $0.id == id }
        message = "\(book.title) removed"
    }

    /// Takes back the last sitting, for a wrong page or a book finished by mistake.
    func dropLastSitting(_ id: Book.ID) {
        change(id, say: { "Back to page \($0.page)" }) { $0.sittings.removeLast() }
    }

    func undo() {
        if let before { books = before }
        before = nil
        message = nil
    }

    private func change(_ id: Book.ID, say: (Book) -> String, _ edit: (inout Book) -> Void) {
        guard let i = books.firstIndex(where: { $0.id == id }) else { return }
        before = books
        edit(&books[i])
        message = say(books[i])
    }
}

extension Library {
    static var sample: Library {
        func made(_ title: String, _ author: String, _ pages: Int, _ spray: Spray, start: Int = 0, ago: Double, every: Double, _ read: [Int]) -> Book {
            var at = start
            let sittings = read.enumerated().map { i, n in
                defer { at += n }
                return Sitting(date: .now.addingTimeInterval(-86400 * (ago + every * Double(read.count - 1 - i))), from: at, to: at + n)
            }
            return Book(title: title, author: author, pages: pages, spray: spray, start: start,
                        added: (sittings.first?.date ?? .now).addingTimeInterval(-3600), sittings: sittings)
        }
        return Library([
            made("The Left Hand of Darkness", "Ursula K. Le Guin", 304, .red, ago: 0.8, every: 1.4, [18, 31, 24, 12, 38, 27, 9, 33, 25]),
            made("Middlemarch", "George Eliot", 880, .green, ago: 2, every: 2.2, [41, 28, 52, 19, 36, 47, 22, 39, 31, 27]),
            made("Tomorrow, and Tomorrow, and Tomorrow", "Gabrielle Zevin", 416, .blue, ago: 4, every: 3, [44, 26, 35, 28]),
            made("Piranesi", "Susanna Clarke", 245, .amber, ago: 6, every: 1.2, [36, 48, 29, 55, 53]),
            made("Braiding Sweetgrass", "Robin Wall Kimmerer", 391, .pink, ago: 9, every: 4, [16, 31]),
            made("Klara and the Sun", "Kazuo Ishiguro", 307, .violet, ago: 21, every: 2, [40, 62, 51, 33, 70, 51]),
            made("The Summer Book", "Tove Jansson", 184, .blue, ago: 38, every: 1.5, [52, 61, 71]),
            made("Kindred", "Octavia E. Butler", 287, .red, ago: 60, every: 2, [55, 48, 71, 39, 74])
        ])
    }
}
