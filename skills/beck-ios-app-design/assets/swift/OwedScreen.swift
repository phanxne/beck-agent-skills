import SwiftUI

// MARK: - Model

struct Night: Identifiable {
    let id: Int
    let date: Date          // the morning you woke up
    let slept: Int          // minutes
}

/// Running sleep debt. Short nights add, long nights pay back, and it never drops below zero:
/// extra sleep is not saved for later.
struct Ledger {
    var nights: [Night]
    var carriedIn: Int
    var need = 480

    func change(_ i: Int) -> Int { need - nights[i].slept }

    func owed(before i: Int) -> Int {
        (0..<i).reduce(carriedIn) { max(0, $0 + change($1)) }
    }
    func owed(after i: Int) -> Int { max(0, owed(before: i) + change(i)) }
    var owedNow: Int { owed(after: nights.count - 1) }
}

extension Ledger {
    static func sample(carriedIn: Int, _ overUnder: [Int]) -> Ledger {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let nights = overUnder.enumerated().map { i, d in
            Night(id: i, date: cal.date(byAdding: .day, value: i - overUnder.count + 1, to: today)!, slept: 480 + d)
        }
        return Ledger(nights: nights, carriedIn: carriedIn)
    }
    static let owing = sample(carriedIn: 65, [-65, -40, 30, -90, -20, 75, 50, -80, -110, -35, 45, 60, -45, -110])
    static let paid = sample(carriedIn: 130, [-45, -60, 20, -75, -30, 60, 70, -25, 40, 35, -20, 65, 50, 70])
}

func duration(_ minutes: Int) -> String {
    let h = minutes / 60, m = minutes % 60
    if h == 0 { return "\(m)m" }
    return m == 0 ? "\(h)h" : "\(h)h \(m)m"
}

func spokenDuration(_ minutes: Int) -> String {
    Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .wide))
}

// MARK: - Palette

/// The whole screen is the skin. It goes from morning yellow to a bruised mauve as the debt grows.
struct Skin {
    typealias RGB = SIMD3<Double>
    var debt: Double        // hours
    var dark: Bool

    private static func hex(_ v: Int) -> RGB {
        RGB(Double(v >> 16 & 255), Double(v >> 8 & 255), Double(v & 255)) / 255
    }
    private static let lightStops: [(Double, RGB)] = [(0, hex(0xFFD24A)), (4, hex(0xF8AC66)), (8, hex(0xE98B72)), (14, hex(0xBF8A97))]
    private static let darkStops: [(Double, RGB)] = [(0, hex(0x4A3508)), (4, hex(0x4A2413)), (8, hex(0x431A17)), (14, hex(0x33202A))]

    private var base: RGB {
        let stops = dark ? Self.darkStops : Self.lightStops
        for (a, b) in zip(stops, stops.dropFirst()) where debt <= b.0 {
            return a.1 + (b.1 - a.1) * max(0, (debt - a.0) / (b.0 - a.0))
        }
        return stops.last!.1
    }
    private func color(_ c: RGB) -> Color { Color(red: c.x, green: c.y, blue: c.z) }
    private func mixed(_ other: RGB, _ t: Double) -> Color { color(base + (other - base) * t) }

    var background: Color { color(base) }
    var lid: Color { dark ? mixed(Self.hex(0xFFB48A), 0.22) : color(base + (Self.hex(0x7A1F2B) - base) * 0.24 + (Self.hex(0xF9AE33) - base - (Self.hex(0x7A1F2B) - base) * 0.24) * max(0, 1 - debt / 3)) }
    var bag: Color { dark ? mixed(Self.hex(0xFFB48A), 0.10) : mixed(Self.hex(0x7A1F2B), 0.12) }
    var line: Color { dark ? mixed(Self.hex(0xFFC9A8), 0.62) : mixed(Self.hex(0x5A1020), 0.78) }
    var text: Color { dark ? color(Self.hex(0xFFEBD9)) : Self.ink }
    var white: Color {
        let t = min(debt / 14, 1)
        return color(Self.hex(0xFFF9EC) + (Self.hex(0xFFE3D6) - Self.hex(0xFFF9EC)) * t)
    }
    static let ink = Color(red: 0.165, green: 0.055, blue: 0.08)
    static let cream = Color(red: 1, green: 0.976, blue: 0.925)
}

// MARK: - Face

/// Two eyes. The lids get heavier with debt, and every hour owed is one crease underneath.
struct Face: View, Animatable {
    var debt: Double        // hours owed
    var debtTomorrow: Double // hours owed if tonight goes to plan
    var gaze: CGPoint       // -1...1
    var blink: Double       // 0 open, 1 shut
    var dark: Bool

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<CGPoint.AnimatableData, Double>> {
        get { .init(.init(debt, debtTomorrow), .init(gaze.animatableData, blink)) }
        set {
            debt = newValue.first.first
            debtTomorrow = newValue.first.second
            gaze.animatableData = newValue.second.first
            blink = newValue.second.second
        }
    }

    var body: some View {
        Canvas { ctx, size in
            for side in [-1.0, 1.0] {
                var c = ctx
                // Both eyes are drawn as a left eye (outer corner at -x); the right one is mirrored.
                c.translateBy(x: size.width / 2, y: 0)
                c.scaleBy(x: -side, y: 1)
                c.translateBy(x: -size.width / 4 + 1, y: 0)
                drawEye(&c, size: size, mirrored: side > 0)
            }
        }
    }

    private func drawEye(_ ctx: inout GraphicsContext, size: CGSize, mirrored: Bool) {
        let skin = Skin(debt: debt, dark: dark)
        let tired = min(debt / 12, 1)
        let rested = max(0, 1 - debt / 3)
        let w = size.width / 2 - 14
        let h = w * (0.80 + 0.14 * rested)
        // With nothing underneath, the eyes settle into the space the creases used.
        let cy = 34 + h / 2 + rested * 34
        let eye = Path(ellipseIn: CGRect(x: -w / 2, y: cy - h / 2, width: w, height: h))

        // Creases, nearest the eye first.
        let count = Int(debt.rounded(.up))
        if count > 0 {
            let room = size.height - (cy + h / 2) - 8
            let gap = min(13.5, room / Double(max(count, 1)))
            let bagDepth = gap * debt + 9
            // The bag is the eye's own outline, stretched downward.
            var below = ctx
            below.clip(to: Path(CGRect(x: -w, y: cy, width: w * 2, height: size.height)))
            below.fill(Path(ellipseIn: CGRect(x: -w / 2, y: cy - h / 2 - bagDepth, width: w, height: h + bagDepth * 2)),
                       with: .color(skin.bag))

            for i in 0..<count {
                let now = min(1, debt - Double(i))
                let later = min(now, max(0, debtTomorrow - Double(i)))
                let reach = max(0.25, 1.02 - 0.035 * Double(i))
                let depth = h / 2 + gap * (Double(i) + 0.72)
                if later < now {
                    ctx.fill(crease(a: w / 2 - 5, b: depth, cy: cy, reach: reach * now, thick: gap * 0.5), with: .color(Skin.cream))
                }
                if later > 0 {
                    ctx.fill(crease(a: w / 2 - 5, b: depth, cy: cy, reach: reach * later, thick: gap * 0.5), with: .color(skin.line))
                }
            }
        }

        // Eyeball
        var ball = ctx
        ball.clip(to: eye)
        ball.fill(eye, with: .color(skin.white))

        let open = (1 - 0.60 * pow(tired, 0.7)) * (1 - blink)
        let r = w * 0.285
        let gx = gaze.x * w * 0.15 * (mirrored ? -1 : 1) + w * 0.03
        let iris = CGPoint(x: gx, y: cy + h * (0.02 + 0.10 * tired) + gaze.y * h * 0.12)
        func disc(_ p: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)) }
        let deep = Color(red: 0.05, green: 0.29, blue: 0.27), bright = Color(red: 0.16, green: 0.56, blue: 0.47)
        ball.fill(disc(iris, r), with: .radialGradient(Gradient(colors: [bright, bright, deep]), center: iris, startRadius: r * 0.4, endRadius: r))
        ball.fill(disc(iris, r * 0.62), with: .color(Skin.ink))
        let glint = CGPoint(x: iris.x + r * 0.34 * (mirrored ? -1 : 1), y: iris.y - r * 0.30)
        ball.fill(disc(glint, r * 0.19), with: .color(Skin.cream))

        // Upper lid. Its edge arches when awake, flattens and slopes to the outer corner when tired.
        let edge = cy - h / 2 + h * (1 - open) + h * 0.11 * rested - h * 0.03 * (1 - rested)
        let arch = h * (0.26 * open - 0.10 * (1 - open))
        let slope = h * 0.10 * tired
        func lidPath(_ dy: Double) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: -w * 0.6, y: edge + arch + slope + dy))
            p.addQuadCurve(to: CGPoint(x: w * 0.6, y: edge + arch - slope + dy),
                           control: CGPoint(x: 0, y: edge - arch + dy))
            return p
        }
        func filled(_ dy: Double) -> Path {
            var p = lidPath(dy)
            p.addLine(to: CGPoint(x: w * 0.6, y: cy - h))
            p.addLine(to: CGPoint(x: -w * 0.6, y: cy - h))
            p.closeSubpath()
            return p
        }
        ball.fill(filled(h * 0.07), with: .color(Skin.ink.opacity(0.16)))
        ball.fill(filled(0), with: .color(skin.lid))
        ball.stroke(lidPath(0), with: .color(Skin.ink), style: .init(lineWidth: 7, lineCap: .round))

        // Lower lid. Pushes up into a smile once the debt is nearly gone.
        if rested > 0 {
            let rise = cy + h / 2 - h * 0.22 * rested
            var smile = Path()
            smile.move(to: CGPoint(x: -w * 0.56, y: rise + h * 0.12))
            smile.addQuadCurve(to: CGPoint(x: w * 0.56, y: rise + h * 0.12), control: CGPoint(x: 0, y: rise - h * 0.17))
            var cheek = smile
            cheek.addLine(to: CGPoint(x: w * 0.56, y: cy + h))
            cheek.addLine(to: CGPoint(x: -w * 0.56, y: cy + h))
            cheek.closeSubpath()
            ball.fill(cheek, with: .color(skin.lid))
            ball.stroke(smile, with: .color(Skin.ink), style: .init(lineWidth: 7 * rested, lineCap: .round))
        }

        // Brow
        let lift = 13 * rested
        let browY = cy - h / 2 - 15 - lift + 7 * tired
        var brow = Path()
        brow.move(to: CGPoint(x: -w * 0.40, y: browY + 9 + 7 * tired - 5 * rested))
        brow.addQuadCurve(to: CGPoint(x: w * 0.36, y: browY + 3 - 5 * tired),
                          control: CGPoint(x: -w * 0.04, y: browY - 13 - 6 * rested + 9 * tired))
        ctx.stroke(brow, with: .color(skin.text), style: .init(lineWidth: 9, lineCap: .round))
    }

    /// A tapered stroke along the bottom of an ellipse, `reach` radians to each side of straight down.
    private func crease(a: Double, b: Double, cy: Double, reach: Double, thick: Double) -> Path {
        var p = Path()
        let steps = 40
        func point(_ k: Int, _ side: Double) -> CGPoint {
            let u = Double(k) / Double(steps) * 2 - 1
            let half = thick / 2 * (1 - u * u) * side
            let t = u * reach
            return CGPoint(x: (a + half) * sin(t), y: cy + (b + half) * cos(t))
        }
        p.addLines((0...steps).map { point($0, 1) } + (0...steps).reversed().map { point($0, -1) })
        p.closeSubpath()
        return p
    }
}

/// The crease mark used in the key.
struct CreaseMark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.maxY * 2))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY), control: CGPoint(x: r.midX, y: r.maxY * 0.7))
        return p
    }
}

// MARK: - Nights

struct NightsChart: View {
    let ledger: Ledger
    @Binding var selected: Int
    let skin: Skin

    private let half: Double = 50
    @ScaledMetric(relativeTo: .caption) private var labelWidth: Double = 62

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Paid back")
                Spacer(minLength: 0)
                Text("\(duration(ledger.need)) need").fontWeight(.bold)
                Spacer(minLength: 0)
                Text("Added")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(skin.text)
            .frame(width: labelWidth, height: half * 2, alignment: .leading)

            GeometryReader { geo in
                let step = geo.size.width / Double(ledger.nights.count)
                HStack(spacing: 0) {
                    ForEach(ledger.nights) { night in column(night, step: step) }
                }
                .background(alignment: .top) {
                    Rectangle().fill(skin.text).frame(height: 1.5).offset(y: half - 0.75)
                }
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                    let i = min(max(Int(g.location.x / step), 0), ledger.nights.count - 1)
                    if i != selected { withAnimation(.spring(duration: 0.45, bounce: 0.15)) { selected = i } }
                })
            }
            .frame(height: half * 2 + 28)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Last 14 nights")
        .accessibilityValue("\(ledger.nights[selected].date.formatted(.dateTime.weekday(.wide).day().month())): slept \(spokenDuration(ledger.nights[selected].slept)), owed \(spokenDuration(ledger.owed(after: selected)))")
        .accessibilityAdjustableAction { direction in
            selected = min(max(selected + (direction == .increment ? 1 : -1), 0), ledger.nights.count - 1)
        }
    }

    private func column(_ night: Night, step: Double) -> some View {
        let over = Double(-ledger.change(night.id))
        let height = max(4, min(abs(over) / 120, 1) * half)
        let isOn = night.id == selected
        return VStack(spacing: 6) {
            ZStack {
                Color.clear
                let bar = UnevenRoundedRectangle(cornerRadii: over >= 0
                    ? .init(topLeading: 5, topTrailing: 5)
                    : .init(bottomLeading: 5, bottomTrailing: 5))
                bar.fill(over >= 0 ? Skin.cream : skin.line)
                    // Cream alone is too faint on the yellow, so paid nights get an outline.
                    .overlay { if over >= 0 { bar.strokeBorder(skin.text, lineWidth: 1.5) } }
                    .frame(width: step - 5, height: height)
                    .offset(y: over >= 0 ? -height / 2 : height / 2)
            }
            .frame(height: half * 2)
            Text(night.date.formatted(.dateTime.weekday(.narrow)))
                .font(.caption.weight(isOn ? .heavy : .medium))
                .foregroundStyle(isOn ? skin.background : skin.text)
                // Fourteen letters share the width, so they stop growing here; VoiceOver reads the full day.
                .dynamicTypeSize(...DynamicTypeSize.large)
                .frame(width: 20, height: 20)
                .background { if isOn { Circle().fill(skin.text) } }
        }
        .frame(width: step)
    }
}

// MARK: - Screen

struct OwedScreen: View {
    @State private var ledger: Ledger
    @State private var selected: Int
    @State private var plannedSleep: Int
    @State private var blink = 0.0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private let wake = 7 * 60

    init(_ ledger: Ledger = .owing) {
        _ledger = State(initialValue: ledger)
        _selected = State(initialValue: ledger.nights.count - 1)
        // Pay back an hour at most: more than that just wrecks the next bedtime.
        _plannedSleep = State(initialValue: ledger.need + min(60, (ledger.owedNow + 14) / 15 * 15))
    }

    private var isToday: Bool { selected == ledger.nights.count - 1 }
    private var owed: Int { ledger.owed(after: selected) }
    private var owedTomorrow: Int { max(0, ledger.owedNow + ledger.need - plannedSleep) }
    private var skin: Skin { Skin(debt: Double(owed) / 60, dark: scheme == .dark) }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        topBar
                        face
                        amount
                        Text(story)
                            .font(.body.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                        Spacer(minLength: 18)
                        NightsChart(ledger: ledger, selected: $selected, skin: skin)
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 16)
                    tonight(bottomInset: geo.safeAreaInsets.bottom)
                }
                .frame(minHeight: geo.size.height + geo.safeAreaInsets.bottom)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .bottom)
        }
        .foregroundStyle(skin.text)
        .background(skin.background.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: selected)
        .sensoryFeedback(.selection, trigger: plannedSleep)
        .task { await blinkForever() }
    }

    private var topBar: some View {
        HStack {
            if isToday {
                Text("This morning").font(.headline)
            } else {
                Button {
                    withAnimation(.spring(duration: 0.5)) { selected = ledger.nights.count - 1 }
                } label: {
                    Label("Back to today", systemImage: "arrow.uturn.backward").font(.headline)
                }
            }
            Spacer()
            Menu {
                Picker("Sleep you need", selection: $ledger.need.animation(.spring(duration: 0.5))) {
                    ForEach([420, 450, 480, 510, 540], id: \.self) { Text(duration($0)).tag($0) }
                }
            } label: {
                HStack(spacing: 5) {
                    Text("Need \(duration(ledger.need))")
                    Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.bold))
                }
                .font(.headline)
            }
            .accessibilityLabel("Sleep you need, \(spokenDuration(ledger.need))")
        }
        .frame(minHeight: 44)
    }

    private var face: some View {
        Face(debt: Double(owed) / 60,
             debtTomorrow: Double(isToday ? min(owed, owedTomorrow) : owed) / 60,
             gaze: isToday ? CGPoint(x: 0, y: owed == 0 ? 0 : 0.5)
                           : CGPoint(x: Double(selected) / Double(ledger.nights.count - 1) * 2 - 1, y: 1),
             blink: blink,
             dark: scheme == .dark)
            .frame(height: 268)
            .padding(.horizontal, -10)
            .accessibilityHidden(true)
    }

    private var amount: some View {
        VStack(alignment: .leading, spacing: -8) {
            // Side by side normally; stacked when large text needs the full width.
            let row = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            row {
                Text(isToday ? "You owe" : "You owed").font(.title3.weight(.semibold))
                if !typeSize.isAccessibilitySize { Spacer() }
                if owed > 0 {
                    key("1 hour owed", skin.line)
                    if isToday && owedTomorrow < owed { key("Paid tonight", Skin.cream) }
                }
            }
            Group {
                if owed == 0 {
                    Text("Nothing")
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        if owed >= 60 { figure(owed / 60, "h") }
                        if owed % 60 > 0 { figure(owed % 60, "m") }
                    }
                }
            }
            .font(.system(size: 124, weight: .black).width(.compressed))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(height: 118)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isToday ? "You owe" : "You owed") \(owed == 0 ? "no" : spokenDuration(owed) + " of") sleep")
    }

    private func key(_ text: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            CreaseMark().fill(color).frame(width: 20, height: 7)
            Text(text).font(.caption.weight(.medium))
        }
        .padding(.leading, typeSize.isAccessibilitySize ? 0 : 8)
    }

    private func figure(_ n: Int, _ unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text("\(n)").monospacedDigit().contentTransition(.numericText(value: Double(n)))
            Text(unit).font(.system(size: 58, weight: .black).width(.compressed))
        }
    }

    private var story: String {
        let slept = ledger.nights[selected].slept, change = ledger.change(selected)
        let before = ledger.owed(before: selected)
        let day = isToday ? "Last night" : ledger.nights[selected].date.formatted(.dateTime.weekday(.wide))
        let start = "\(day)\u{2019}s \(duration(slept))"
        if change > 0 { return "\(start) added \(duration(change))." }
        if change == 0 { return "\(start) was exactly what you need." }
        if before == 0 { return "\(start) had nothing to pay back." }
        if owed == 0 { return "\(start) paid off the last \(duration(before))." }
        return "\(start) paid back \(duration(-change))."
    }

    private func tonight(bottomInset: Double) -> some View {
        let bed = (wake - plannedSleep + 1440) % 1440
        let time = Calendar.current.date(bySettingHour: bed / 60, minute: bed % 60, second: 0, of: .now)!
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Tonight, asleep by").font(.subheadline.weight(.medium))
                    Text(time.formatted(date: .omitted, time: .shortened))
                        .font(.system(.largeTitle, weight: .black).width(.condensed))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                Spacer()
                step("minus", "Earlier", by: 15, limit: plannedSleep < 660)
                step("plus", "Later", by: -15, limit: plannedSleep > 300)
            }
            Text(planStory).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Skin.cream)
        .padding(.horizontal, 22)
        .padding(.top, 16)
        .padding(.bottom, max(bottomInset, 16))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(scheme == .dark ? Color.black.opacity(0.45) : Skin.ink)
    }

    private var planStory: String {
        let now = ledger.owedNow, diff = plannedSleep - ledger.need
        let base = "\(duration(plannedSleep)) of sleep. You\u{2019}d wake at 7:00"
        if now == 0 && diff >= 0 { return "\(base) still owing nothing." }
        if owedTomorrow == 0 { return "\(base) all paid up." }
        return "\(base) owing \(duration(owedTomorrow))."
    }

    private func step(_ symbol: String, _ name: String, by delta: Int, limit: Bool) -> some View {
        Button {
            withAnimation(.snappy) {
                plannedSleep += delta
                selected = ledger.nights.count - 1
            }
        } label: {
            Image(systemName: symbol).font(.title3.weight(.bold))
                .frame(width: 50, height: 50)
                .background(Skin.cream.opacity(0.16), in: .circle)
        }
        .disabled(!limit)
        .opacity(limit ? 1 : 0.4)
        .accessibilityLabel("\(name) by 15 minutes")
    }

    private func blinkForever() async {
        guard !reduceMotion else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 5...7)))
            let slow = 0.09 + min(Double(owed) / 60, 12) * 0.022   // tired blinks drag
            withAnimation(.easeIn(duration: slow)) { blink = 1 }
            try? await Task.sleep(for: .seconds(slow + 0.04))
            withAnimation(.easeOut(duration: slow * 1.6)) { blink = 0 }
        }
    }
}
