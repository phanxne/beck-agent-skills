import SwiftUI

/// A book seen from its lower edge. The left block is what has been read, one layer per
/// sitting; the right block is what is left, one layer per sitting to go.
/// `shut` is 1 when closed after the last page, -1 when closed before the first, 0 when open.
struct BookEdge: View, Animatable {
    var read: Double
    var pages: Double
    var spray: Spray
    var marks: [Int] = []
    var pace: Int?
    var shut: Double = 0
    /// Pages of the current sitting or the chosen one, drawn lighter.
    var lit: ClosedRange<Double>?
    /// Position of a page being turned: 0 right, 1 left.
    var leaf: Double?
    var lift: Double = 1
    /// Half the width when it can open, nearly all of it for books that stay shut.
    var span: Double = 0.5

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>> {
        get { .init(.init(read, pages), .init(shut, span)) }
        set { read = newValue.first.first; pages = newValue.first.second; shut = newValue.second.first; span = newValue.second.second }
    }

    static func thickness(_ pages: Double, width: Double, lift: Double) -> Double {
        165 * lift * width / 345 * pow(min(max(pages, 40), 1400) / 900, 0.62)
    }
    /// The wanted lift, or less for a brick that would not fit.
    static func fit(_ pages: Int, lift: Double, tallest: Double) -> Double {
        lift * min(1, tallest / (thickness(Double(pages), width: 345, lift: lift) * 1.13))
    }
    static func height(_ book: Book, width: Double, lift: Double) -> Double {
        let share = Double(max(book.page, book.left)) / Double(book.pages)
        return thickness(Double(book.pages), width: width, lift: lift) * share * 1.12 + 8
    }

    private let headroom: CGFloat = 120

    var body: some View {
        Canvas { g, size in draw(&g, size) }
            .padding(.top, -headroom)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }

    private func draw(_ g: inout GraphicsContext, _ size: CGSize) {
        let k = min(1, max(0.5, size.width / 345))
        let cover = 7 * k
        let half = size.width * span
        let mid = size.width / 2 + shut * half / 2
        let base = size.height - cover
        let T = Self.thickness(pages, width: size.width * span * 2, lift: lift)
        let c = abs(shut)

        // The outline of a block of pages up to height h, on side d.
        func block(_ d: Double, _ h: Double) -> Path {
            func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * c }
            let reach = half - 7 * k
            return Path { p in
                p.move(to: CGPoint(x: mid, y: base))
                p.addLine(to: CGPoint(x: mid, y: base - h * c))
                p.addCurve(to: CGPoint(x: mid + d * (reach - h * mix(0.2, 0)), y: base - h * mix(0.9, 1)),
                           control1: CGPoint(x: mid + d * half * 0.03, y: base - h * mix(1.36, 1)),
                           control2: CGPoint(x: mid + d * half * 0.42, y: base - h * mix(1.12, 1)))
                p.addLine(to: CGPoint(x: mid + d * reach, y: base))
                p.closeSubpath()
            }
        }

        func shade(_ d: Double, _ shape: Path) {
            g.fill(shape, with: .linearGradient(Gradient(colors: [.black.opacity(0.2 * (1 - c)), .clear]),
                                                startPoint: CGPoint(x: mid, y: 0), endPoint: CGPoint(x: mid + d * half * 0.2, y: 0)))
        }

        let toRead = max(0, pages - read)
        if toRead > 0.01 {
            let h = T * toRead / pages
            let shape = block(1, h)
            g.fill(shape, with: .color(Tone.paper))
            let step = Double(pace ?? 30) / pages * T
            var y = step
            while y < h - 1.5 {
                g.stroke(top(block(1, y)), with: .color(Tone.paperLine.opacity(pace == nil ? 0.35 : min(0.8, step / 7))), lineWidth: 1)
                y += step
            }
            shade(1, shape)
        }
        if read > 0.01 {
            let h = T * read / pages
            let shape = block(-1, h)
            g.fill(shape, with: .color(spray.page))
            if let lit, lit.lowerBound < read {
                // The band between two heights.
                var band = g
                band.clip(to: shape)
                if lit.lowerBound > 0 { band.clip(to: block(-1, T * lit.lowerBound / pages), options: .inverse) }
                band.fill(block(-1, T * min(lit.upperBound, read) / pages), with: .color(.white.opacity(0.6)))
            }
            for (i, mark) in marks.enumerated() where mark > 0 && Double(mark) < read - 0.5 {
                let before = i > 0 ? marks[i - 1] : 0
                let step = Double(mark - before) / pages * T
                g.stroke(top(block(-1, T * Double(mark) / pages)), with: .color(.white.opacity(min(0.75, 0.25 + step / 10))), lineWidth: 1)
            }
            shade(-1, shape)
        }

        if let leaf {
            let angle = Double.pi * min(max(leaf, 0.03), 0.97)
            let root = CGPoint(x: mid, y: base - 4 * k)
            let long = half * 0.94
            let tip = CGPoint(x: root.x + cos(angle) * long, y: root.y - sin(angle) * long * 0.82 - T * 0.3)
            let bend = CGPoint(x: root.x + cos(angle) * long * 0.2, y: root.y - long * 0.55 - T * 0.25)
            g.stroke(Path { $0.move(to: root); $0.addQuadCurve(to: tip, control: bend) },
                     with: .color(Tone.paper), style: StrokeStyle(lineWidth: 3 * k, lineCap: .round))
        }

        // One cover: a board on each side and a spine between them.
        let side: Double = shut < 0 ? -1 : 1
        let full = T * (shut < 0 ? toRead : read) / pages
        let floor = base + cover / 2
        let hinge = CGPoint(x: mid, y: floor - (full + cover) * c)
        let board = half - cover / 2
        let turn = Double.pi * c
        let line = Path { p in
            p.move(to: CGPoint(x: mid - side * board, y: floor))
            p.addLine(to: CGPoint(x: mid, y: floor))
            p.addQuadCurve(to: hinge, control: CGPoint(x: mid + side * 5 * k * c, y: (floor + hinge.y) / 2))
            p.addLine(to: CGPoint(x: mid + side * cos(turn) * board, y: hinge.y - sin(turn) * board))
        }
        g.stroke(line, with: .color(spray.cover), style: StrokeStyle(lineWidth: cover, lineCap: .round, lineJoin: .round))
    }

    /// A page line follows only the upper edge of its block.
    private func top(_ outline: Path) -> Path {
        Path { p in
            var last = CGPoint.zero
            outline.forEach { element in
                switch element {
                case .move(let to): last = to
                case .line(let to): last = to
                case .curve(let to, let a, let b): p.move(to: last); p.addCurve(to: to, control1: a, control2: b); last = to
                default: break
                }
            }
        }
    }
}

extension BookEdge {
    init(_ book: Book, lift: Double = 1, span: Double = 0.5, lit: ClosedRange<Double>? = nil) {
        self.init(read: Double(book.page), pages: Double(book.pages), spray: book.spray,
                  marks: [book.start] + book.sittings.map(\.to), pace: book.pace,
                  shut: book.finished ? 1 : (book.page == 0 ? -1 : 0), lit: lit, lift: lift, span: span)
    }
}
