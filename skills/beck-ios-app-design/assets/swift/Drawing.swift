import SwiftUI

/// The smallest useful pattern for a drawing that is data: one `Animatable` value goes in,
/// and every position is worked out from it. Replace the shape with your own.
struct Drawing: View, Animatable {
    var done: Double                    // 0...1, the only thing that changes
    var ink: Color
    var paper: Color

    var animatableData: Double {        // SwiftUI redraws with every value in between
        get { done }
        set { done = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let value = min(max(done, 0), 1)        // springs overshoot
            let edge = size.width * value
            let box = CGRect(origin: .zero, size: size)
            context.fill(Path(box), with: .color(paper))
            context.fill(Path(CGRect(x: 0, y: 0, width: edge, height: size.height)), with: .color(ink))
        }
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue(Text(done, format: .percent.precision(.fractionLength(0))))
    }
}

struct DrawingDemo: View {
    @State private var done = 0.3
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(spacing: 24) {
            Drawing(done: done, ink: .indigo, paper: .indigo.opacity(0.15)).frame(height: 120)
            Button("Add a little") {
                withAnimation(still ? nil : .spring(duration: 0.4, bounce: 0.2)) { done = min(done + 0.2, 1) }
            }
        }
        .padding(24)
    }
}
