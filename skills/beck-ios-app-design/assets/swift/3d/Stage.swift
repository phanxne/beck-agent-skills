import SceneKit
import SwiftUI

// A small 3D stage for hero objects: studio lighting, turned shapes and a transparent
// SceneKit view. Everything is generated in code, so no model files are needed.

/// Hosts a scene over a SwiftUI background. Call `update` work from the owning view's state.
struct StageView: UIViewRepresentable {
    let scene: SCNScene
    let camera: SCNNode
    /// Keep true only while something moves by itself; a still scene should not redraw.
    var animating = true

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = scene
        view.pointOfView = camera
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.isUserInteractionEnabled = false
        view.preferredFramesPerSecond = 60
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.rendersContinuously = animating
        view.isPlaying = animating
    }
}

extension Color {
    /// `Color(hex: 0xFF8800)`
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

enum Stage {
    static func color(_ hex: UInt32) -> UIColor { UIColor(Color(hex: hex)) }

    static func camera(position: SCNVector3, lookAt target: SCNVector3, fieldOfView: CGFloat = 28) -> SCNNode {
        let node = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = fieldOfView
        camera.projectionDirection = .vertical
        camera.zNear = 0.1
        camera.zFar = 100
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        node.camera = camera
        node.position = position
        node.look(at: target)
        return node
    }

    /// Physically based material. Low roughness is glossy, high roughness is matte.
    static func material(_ hex: UInt32, roughness: CGFloat, metalness: CGFloat = 0) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color(hex)
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        return m
    }

    /// Soft key light that casts a shadow.
    static func key(from position: SCNVector3, to target: SCNVector3, intensity: CGFloat, color: UIColor = .white) -> SCNNode {
        let light = SCNLight()
        light.type = .directional
        light.intensity = intensity
        light.color = color
        light.castsShadow = true
        light.shadowMode = .forward
        light.shadowSampleCount = 32
        light.shadowRadius = 14
        light.shadowMapSize = CGSize(width: 2048, height: 2048)
        light.shadowColor = UIColor.black.withAlphaComponent(0.45)
        light.orthographicScale = 6
        light.automaticallyAdjustsShadowProjection = true
        let node = SCNNode()
        node.light = light
        node.position = position
        node.look(at: target)
        return node
    }

    /// A drawn photo studio: gradient room plus soft boxes. Reflections are what make objects look real.
    static func studio(top: UInt32, bottom: UInt32, box: UInt32 = 0xFFFFFF) -> UIImage {
        let size = CGSize(width: 1024, height: 512)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let c = ctx.cgContext
            let gradient = CGGradient(colorsSpace: nil, colors: [color(top).cgColor, color(bottom).cgColor] as CFArray, locations: [0, 1])!
            c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            c.setShadow(offset: .zero, blur: 40, color: color(box).cgColor)
            c.setFillColor(color(box).cgColor)
            for r in [CGRect(x: 90, y: 90, width: 150, height: 210), CGRect(x: 620, y: 60, width: 70, height: 260), CGRect(x: 380, y: 10, width: 180, height: 50)] {
                c.addPath(UIBezierPath(roundedRect: r, cornerRadius: 24).cgPath)
                c.fillPath()
            }
        }
    }

    /// Spins a profile around the vertical axis, like clay on a wheel. Points are (radius, height),
    /// listed from the bottom of the outside, over the rim and down the inside.
    static func turned(_ profile: [SIMD2<Float>], segments: Int = 96, wobble: Float = 0) -> SCNGeometry {
        var vertices: [SCNVector3] = [], normals: [SCNVector3] = [], uvs: [CGPoint] = [], indices: [Int32] = []
        let n = profile.count
        for (i, p) in profile.enumerated() {
            let tangent = profile[min(i + 1, n - 1)] - profile[max(i - 1, 0)]
            let length = max((tangent.x * tangent.x + tangent.y * tangent.y).squareRoot(), 1e-5)
            let normal = SIMD2(tangent.y / length, -tangent.x / length)
            for s in 0...segments {
                let a = Float(s) / Float(segments) * 2 * .pi
                let r = p.x * (1 + wobble * (sin(a * 3 + p.y * 2) * 0.6 + sin(a * 5 + 1.3) * 0.4))
                vertices.append(SCNVector3(cos(a) * r, p.y, sin(a) * r))
                normals.append(SCNVector3(cos(a) * normal.x, normal.y, sin(a) * normal.x))
                uvs.append(CGPoint(x: Double(s) / Double(segments), y: 1 - Double(i) / Double(n - 1)))
            }
        }
        let row = Int32(segments + 1)
        for i in 0..<Int32(n - 1) {
            for s in 0..<Int32(segments) {
                let a = i * row + s, b = a + row
                indices += [a, b, a + 1, a + 1, b, b + 1]
            }
        }
        return SCNGeometry(sources: [.init(vertices: vertices), .init(normals: normals), .init(textureCoordinates: uvs)],
                           elements: [.init(indices: indices, primitiveType: .triangles)])
    }

    /// Rounds the corners of a coarse profile (Catmull-Rom), so rims catch the light.
    static func smooth(_ points: [SIMD2<Float>], steps: Int = 8) -> [SIMD2<Float>] {
        var out: [SIMD2<Float>] = []
        for i in 0..<(points.count - 1) {
            let p0 = points[max(i - 1, 0)], p1 = points[i], p2 = points[i + 1], p3 = points[min(i + 2, points.count - 1)]
            for s in 0..<steps {
                let t = Float(s) / Float(steps)
                let a = 2 * p1, b = (p2 - p0) * t
                let c = (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                let d = (3 * p1 - p0 - 3 * p2 + p3) * t * t * t
                var q = (a + b + c + d) * 0.5
                q.x = max(q.x, 0)
                out.append(q)
            }
        }
        out.append(points[points.count - 1])
        return out
    }

    /// Free-form surface for anything not round: cushions, stones, cloth, hills, waves.
    /// `point` gets u and v from -1 to 1 and returns a position. Normals come from the neighbours.
    /// If the result looks inside out, swap the sign of u.
    static func surface(columns: Int = 120, rows: Int = 80, _ point: (Float, Float) -> SIMD3<Float>) -> SCNGeometry {
        var points: [SIMD3<Float>] = [], uvs: [CGPoint] = [], normals: [SCNVector3] = [], indices: [Int32] = []
        for r in 0...rows {
            for c in 0...columns {
                let u = Float(c) / Float(columns) * 2 - 1, v = Float(r) / Float(rows) * 2 - 1
                points.append(point(u, v))
                uvs.append(CGPoint(x: CGFloat(u + 1) / 2, y: CGFloat(v + 1) / 2))
            }
        }
        let w = columns + 1
        for r in 0...rows {
            for c in 0...columns {
                let across = points[r * w + min(c + 1, columns)] - points[r * w + max(c - 1, 0)]
                let down = points[min(r + 1, rows) * w + c] - points[max(r - 1, 0) * w + c]
                let n = simd_cross(down, across), length = simd_length(n)
                // Rows can shrink to a point at a pole; there the outward direction stands in.
                normals.append(SCNVector3(length > 1e-7 ? n / length : simd_normalize(points[r * w + c] + SIMD3(0, 1e-5, 0))))
                if r < rows, c < columns {
                    let a = Int32(r * w + c), b = a + Int32(w)
                    indices += [a, b, a + 1, a + 1, b, b + 1]
                }
            }
        }
        return SCNGeometry(sources: [.init(vertices: points.map { SCNVector3($0) }), .init(normals: normals), .init(textureCoordinates: uvs)],
                           elements: [.init(indices: indices, primitiveType: .triangles)])
    }

    /// Smooth noise from 0 to 1, for dents, creases and worn edges.
    static func noise(_ p: SIMD3<Float>) -> Float {
        let i = p.rounded(.down), f = p - i, w = f * f * (3 - 2 * f)
        func corner(_ x: Float, _ y: Float, _ z: Float) -> Float {
            let s = sin((i.x + x) * 127.1 + (i.y + y) * 311.7 + (i.z + z) * 74.7) * 43758.547
            return s - s.rounded(.down)
        }
        func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
        return mix(mix(mix(corner(0, 0, 0), corner(1, 0, 0), w.x), mix(corner(0, 1, 0), corner(1, 1, 0), w.x), w.y),
                   mix(mix(corner(0, 0, 1), corner(1, 0, 1), w.x), mix(corner(0, 1, 1), corner(1, 1, 1), w.x), w.y), w.z)
    }

    /// Blends two colors, for materials and lights that follow state.
    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UIColor {
        func channel(_ shift: UInt32) -> CGFloat {
            let x = Double(a >> shift & 0xFF), y = Double(b >> shift & 0xFF)
            return (x + (y - x) * min(max(t, 0), 1)) / 255
        }
        return UIColor(red: channel(16), green: channel(8), blue: channel(0), alpha: 1)
    }
}

/// Repeatable random numbers from 0 to 1, so an object looks the same on every launch.
struct Dice {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 | 1 }
    mutating func next() -> Float {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return Float(state >> 40) / Float(1 << 24)
    }
}
