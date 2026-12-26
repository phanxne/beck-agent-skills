import SceneKit
import SwiftUI

/// Focus timer. Object: a candle as tall as the time you set. Gesture: turn the dial.
/// The candle is the progress bar, so the screen needs no other one.
struct WickScreen: View {
    /// Real seconds per minute. Lower it to watch a whole session in a preview.
    var secondsPerMinute: Double = 60

    private enum Phase { case setting, burning, done }

    @State private var phase: Phase = .setting
    @State private var minutes = 25
    @State private var endsAt = Date.now
    @State private var session = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let flame = Color(hex: 0xFFB45C)

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1 : 1 / 30, paused: phase != .burning)) { context in
            let left = remaining(at: context.date)
            ZStack {
                Candle(level: max(left / 60, 0.02), lit: phase == .burning, sway: !reduceMotion)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                VStack(spacing: 0) {
                    headline.frame(maxWidth: .infinity, alignment: .leading)
                    Spacer(minLength: 0)
                    HeroNumber(value: clock(left), unit: phase == .setting ? "min" : "", size: 88, design: .serif)
                    controls.padding(.top, 8)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
        }
        .background { Color(hex: 0x0B0706).ignoresSafeArea() }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: phase) { _, now in now == .done }
        .task(id: session) {
            guard phase == .burning else { return }
            try? await Task.sleep(for: .seconds(max(endsAt.timeIntervalSinceNow, 0)))
            guard !Task.isCancelled else { return }
            withAnimation(.smooth(duration: 0.8)) { phase = .done }
        }
    }

    @ViewBuilder private var headline: some View {
        Group {
            switch phase {
            case .setting: TwoToneHeadline(first: "How long", second: "will you stay?")
            case .burning: TwoToneHeadline(first: "Lit.", second: "Nothing else matters.")
            case .done: TwoToneHeadline(first: "Burned down.", second: "\(minutes) minutes, all yours.")
            }
        }
        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(.blurReplace))
    }

    @ViewBuilder private var controls: some View {
        VStack(spacing: 20) {
            RulerDial(value: $minutes, range: 5...60, step: 5, majorEvery: 3, spacing: 22, accent: flame,
                      label: "Session length", describe: { "\($0) minutes" })
                .opacity(phase == .setting ? 1 : 0)
                .allowsHitTesting(phase == .setting)
                .accessibilityHidden(phase != .setting)
            Button(phase == .setting ? "Light it" : phase == .burning ? "Blow it out" : "New candle", action: advance)
                .buttonStyle(PrimaryPillStyle(fill: phase == .burning ? .white.opacity(0.16) : flame,
                                              label: phase == .burning ? .white : Color(hex: 0x2A1606)))
        }
    }

    private func advance() {
        withAnimation(.smooth(duration: 0.5)) {
            if phase == .setting {
                endsAt = .now.addingTimeInterval(Double(minutes) * secondsPerMinute)
                phase = .burning
            } else {
                phase = .setting
            }
        }
        session += 1
    }

    /// Minutes left, fractional.
    private func remaining(at date: Date) -> Double {
        switch phase {
        case .setting: Double(minutes)
        case .burning: min(max(endsAt.timeIntervalSince(date) / secondsPerMinute, 0), Double(minutes))
        case .done: 0
        }
    }

    private func clock(_ left: Double) -> String {
        guard phase == .burning else { return "\(Int(left))" }
        let seconds = Int((left * 60).rounded(.up))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

/// The candle as a lit 3D object. The flame is the only strong light in the room.
private final class CandleStage {
    let scene = SCNScene()
    let camera = Stage.camera(position: SCNVector3(0, 5.2, 18), lookAt: SCNVector3(0, 1.0, 0), fieldOfView: 30)
    private let body = SCNNode(), top = SCNNode(), flame = SCNNode(), light = SCNNode()
    private let wax = Stage.material(0xE9D3B0, roughness: 0.42)
    private let fire = SCNMaterial()
    private static let lip: Float = 0.42
    static let tallest: Float = 3.0

    init() {
        scene.lightingEnvironment.contents = Stage.studio(top: 0x2B2230, bottom: 0x120B08, box: 0xE0C6A8)
        scene.lightingEnvironment.intensity = 0.55
        camera.camera?.bloomIntensity = 0.45
        camera.camera?.bloomThreshold = 0.9
        camera.camera?.bloomBlurRadius = 18

        // Wax lets light through, so the top glows from inside and fades downward.
        wax.shaderModifiers = [.surface: """
        #pragma arguments
        float topY;
        float glow;
        #pragma body
        float3 world = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
        float depth = max(topY - world.y, 0.0);
        _surface.emission.rgb += (float3(1.0, 0.50, 0.17) * exp(-depth * 1.5) * 0.85
                                + float3(0.75, 0.16, 0.03) * exp(-depth * 0.6) * 0.28) * glow;
        """]
        wax.isDoubleSided = true

        body.geometry = Stage.turned([.init(0.86, 0), .init(0.86, 0.33), .init(0.86, 0.66), .init(0.86, 1)], wobble: 0.012)
        top.geometry = Stage.turned(Stage.smooth([
            .init(0.86, -0.02), .init(0.865, 0.18), .init(0.86, 0.32), .init(0.80, 0.42), .init(0.71, 0.38),
            .init(0.63, 0.24), .init(0.5, 0.17), .init(0.25, 0.15), .init(0, 0.15),
        ]), wobble: 0.012)
        body.geometry?.materials = [wax]
        top.geometry?.materials = [wax]

        // Melted wax, a glossy pool inside the rim.
        let pool = SCNNode(geometry: SCNCylinder(radius: 0.64, height: 0.02))
        let melted = Stage.material(0xF2B96A, roughness: 0.04)
        melted.emission.contents = Stage.color(0x8A3E0C)
        pool.geometry?.materials = [melted]
        pool.position.y = 0.25
        top.addChildNode(pool)

        // Drips taper and sit mostly inside the candle, so they read as run wax.
        for (angle, length, width) in [(1.15, 0.95, 0.10), (1.75, 0.5, 0.085), (0.45, 0.62, 0.075), (2.5, 0.8, 0.09)] as [(Float, CGFloat, CGFloat)] {
            let l = Float(length), w = Float(width)
            let drip = SCNNode(geometry: Stage.turned(Stage.smooth([
                .init(0, -l), .init(w * 0.8, -l + w * 0.5), .init(w, -l + w * 1.3), .init(w * 0.62, -l * 0.55),
                .init(w * 0.8, -l * 0.15), .init(w * 1.5, 0.1), .init(0, 0.2),
            ]), segments: 24))
            drip.geometry?.materials = [wax]
            drip.position = SCNVector3(cos(angle) * 0.82, 0.2, sin(angle) * 0.82)
            top.addChildNode(drip)
        }

        let wick = SCNNode(geometry: SCNCapsule(capRadius: 0.032, height: 0.46))
        wick.geometry?.materials = [Stage.material(0x120C09, roughness: 1)]
        wick.position = SCNVector3(0, 0.42, 0)
        wick.eulerAngles.z = -0.12
        top.addChildNode(wick)

        fire.lightingModel = .constant
        fire.diffuse.contents = UIColor.white
        fire.blendMode = .add
        fire.writesToDepthBuffer = false
        fire.shaderModifiers = [.fragment: """
        #pragma transparent
        #pragma arguments
        float sway;
        #pragma body
        float t = scn_frame.time * sway;
        float2 uv = _surface.diffuseTexcoord;
        float y = 1.0 - uv.y;
        float x = (uv.x - 0.5) * 2.0;
        x += (sin(t * 2.3 + y * 3.0) * 0.10 + sin(t * 5.9 - y * 6.0) * 0.045) * y * y;
        float tall = 0.90 + 0.05 * sin(t * 4.1) + 0.03 * sin(t * 9.7);
        float h = clamp(y / tall, 0.0, 1.0);
        float w = 0.95 * pow(h, 0.55) * pow(1.0 - h, 0.85) + 0.001;
        float d = abs(x) / w;
        float shape = (1.0 - smoothstep(0.55, 1.0, d)) * step(y, tall);
        float core = 1.0 - smoothstep(0.0, 0.75, d);
        float3 col = mix(float3(1.0, 0.38, 0.06), float3(1.0, 0.86, 0.52), core);
        col = mix(col, float3(1.0, 0.97, 0.86), core * (1.0 - smoothstep(0.35, 0.8, h)));
        float base = 1.0 - smoothstep(0.02, 0.20, h);
        col = mix(col, float3(0.16, 0.30, 0.95), base * 0.75);
        float a = shape * mix(1.0, 0.35, base);
        _output.color = float4(col * a * 1.35, a);
        """]
        let sheet = SCNPlane(width: 0.92, height: 1.75)
        sheet.materials = [fire]
        flame.geometry = sheet
        flame.constraints = [{ let c = SCNBillboardConstraint(); c.freeAxes = .Y; return c }()]
        flame.pivot = SCNMatrix4MakeTranslation(0, -0.875, 0)
        flame.position = SCNVector3(0.02, 0.5, 0)
        flame.renderingOrder = 10
        top.addChildNode(flame)

        let omni = SCNLight()
        omni.type = .omni
        omni.color = Stage.color(0xFFA24D)
        omni.attenuationStartDistance = 0
        omni.attenuationEndDistance = 14
        omni.attenuationFalloffExponent = 2
        // The wax already glows through its own shader, so this stays dim and the wood is painted light.
        light.light = omni
        light.position = SCNVector3(0, 1.25, 0.35)
        top.addChildNode(light)

        let dish = SCNNode(geometry: Stage.turned(Stage.smooth([
            .init(0, 0), .init(1.0, 0), .init(1.35, 0.06), .init(1.62, 0.30), .init(1.68, 0.36), .init(1.60, 0.36),
            .init(1.32, 0.16), .init(1.0, 0.11), .init(0, 0.11),
        ])))
        let brass = Stage.material(0xC98F45, roughness: 0.24, metalness: 1)
        brass.isDoubleSided = true
        dish.geometry?.materials = [brass]
        let table = SCNFloor()
        table.reflectivity = 0.12
        table.reflectionFalloffEnd = 2.5
        // Matte, so the flame leaves a soft pool of light and the number stays readable on it.
        let wood = SCNMaterial()
        wood.lightingModel = .lambert
        wood.diffuse.contents = Stage.color(0xD08A55)
        table.firstMaterial = wood
        let ground = SCNNode(geometry: table)
        body.position.y = 0.1
        // The table fades into the screen's background, so there is no horizon line.
        scene.fogColor = Stage.color(0x0B0706)
        scene.fogStartDistance = 18
        scene.fogEndDistance = 25
        for node in [body, top, dish, ground, camera] { scene.rootNode.addChildNode(node) }
        let rim = Stage.key(from: SCNVector3(-5, 5, -4), to: SCNVector3(0, 1.5, 0), intensity: 160, color: Stage.color(0x8FA2FF))
        scene.rootNode.addChildNode(rim)
    }

    /// `level` is 0 to 1 of the tallest candle.
    func set(level: Double, lit: Bool, sway: Bool) {
        let height = max(Float(level) * Self.tallest - Self.lip, 0.02)
        body.scale = SCNVector3(1, height, 1)
        top.position.y = 0.1 + height
        wax.setValue(0.1 + height + Self.lip, forKey: "topY")
        fire.setValue(Float(sway ? 1 : 0), forKey: "sway")
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.7
        wax.setValue(Float(lit ? 1 : 0), forKey: "glow")
        flame.scale = lit ? SCNVector3(1, 1, 1) : SCNVector3(0.01, 0.01, 0.01)
        flame.opacity = lit ? 1 : 0
        light.light?.intensity = lit ? 110 : 0
        scene.lightingEnvironment.intensity = lit ? 0.5 : 2.2
        SCNTransaction.commit()
    }
}

/// Animatable, so the candle grows smoothly between dial steps.
private struct Candle: View, Animatable {
    var level: Double
    let lit: Bool
    let sway: Bool
    @State private var stage = CandleStage()

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    var body: some View {
        let _ = stage.set(level: level, lit: lit, sway: sway)
        StageView(scene: stage.scene, camera: stage.camera)
    }
}

#Preview { WickScreen(secondsPerMinute: 1) }

// MARK: Parts used by this screen

/// Two short lines: the first carries the fact, the second the feeling or detail.
private struct TwoToneHeadline: View {
    let first: String
    let second: String
    var secondStyle: AnyShapeStyle = AnyShapeStyle(.secondary)
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(first).foregroundStyle(.primary)
            Text(second).foregroundStyle(secondStyle)
        }
        .font(.largeTitle.weight(.semibold))
        .tracking(-0.8)
        .multilineTextAlignment(alignment == .center ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The one big number on a screen. Digits roll when the value changes.
private struct HeroNumber: View {
    let value: String
    var unit: String = ""
    var size: CGFloat = 84
    var design: Font.Design = .rounded

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value)
                .font(.system(size: size, weight: .semibold, design: design))
                .monospacedDigit()
                .tracking(-2)
                .contentTransition(.numericText())
            if !unit.isEmpty {
                Text(unit).font(.title3.weight(.medium)).foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }
}

/// The single main action of a screen. Use one per screen.
private struct PrimaryPillStyle: ButtonStyle {
    var fill: Color = .primary
    var label: Color = Color(uiColor: .systemBackground)
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(label)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: Capsule())
            .opacity(isEnabled ? 1 : 0.35)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

/// A ruler you drag under a fixed needle. One tick of haptics per step.
private struct RulerDial: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step = 1
    var majorEvery = 5
    var spacing: CGFloat = 14
    var accent: Color = .accentColor
    let label: String
    var describe: (Int) -> String = { "\($0)" }

    /// Position in steps from the start of the range; fractional during a drag.
    @State private var position: CGFloat = 0
    @State private var dragStart: CGFloat?

    private var last: CGFloat { CGFloat((range.upperBound - range.lowerBound) / step) }

    var body: some View {
        DialTicks(position: position, count: Int(last), firstStep: range.lowerBound / step, majorEvery: majorEvery, spacing: spacing)
            .overlay { Capsule().fill(accent).frame(width: 3, height: 44) }
            .frame(height: 56)
            .mask(LinearGradient(stops: [
                .init(color: .clear, location: 0), .init(color: .black, location: 0.3),
                .init(color: .black, location: 0.7), .init(color: .clear, location: 1),
            ], startPoint: .leading, endPoint: .trailing))
            .contentShape(Rectangle())
            .gesture(drag)
            .onAppear { position = steps(value) }
            .onChange(of: value) { _, new in
                if dragStart == nil { withAnimation(.snappy) { position = steps(new) } }
            }
            .sensoryFeedback(.selection, trigger: value)
            .accessibilityRepresentation {
                Slider(value: Binding(get: { Double(value) }, set: { value = Int($0.rounded()) }),
                       in: Double(range.lowerBound)...Double(range.upperBound), step: Double(step)) { Text(label) }
                    .accessibilityValue(describe(value))
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { g in
                let start = dragStart ?? position
                dragStart = start
                set(start - g.translation.width / spacing)
            }
            .onEnded { g in
                let start = dragStart ?? position
                let target = min(max(start - g.predictedEndTranslation.width / spacing, 0), last).rounded()
                withAnimation(.spring(duration: 0.45, bounce: 0.1)) {
                    position = target
                    value = range.lowerBound + Int(target) * step
                }
                dragStart = nil
            }
    }

    private func set(_ raw: CGFloat) {
        // Resist past the ends instead of stopping dead.
        if raw < 0 { position = raw / 3 }
        else if raw > last { position = last + (raw - last) / 3 }
        else { position = raw }
        let new = range.lowerBound + Int(min(max(raw, 0), last).rounded()) * step
        if new != value { withAnimation(.snappy(duration: 0.2)) { value = new } }
    }

    private func steps(_ v: Int) -> CGFloat { CGFloat((v - range.lowerBound) / step) }
}

private struct DialTicks: View, Animatable {
    var position: CGFloat
    let count: Int
    let firstStep: Int
    let majorEvery: Int
    let spacing: CGFloat

    var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        Canvas { ctx, size in
            for i in 0...count {
                let x = size.width / 2 + (CGFloat(i) - position) * spacing
                guard x > -2, x < size.width + 2 else { continue }
                let major = (firstStep + i) % majorEvery == 0
                let h: CGFloat = major ? 26 : 14
                let rect = CGRect(x: x - 1, y: (size.height - h) / 2, width: 2, height: h)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 1),
                         with: .style(.primary.opacity(major ? 0.7 : 0.3)))
            }
        }
    }
}
