#if DEBUG
import SwiftUI

/// The app icon: a stepped burn-down line inside a HUD frame, drawn in a
/// fixed 1024×1024 design space.
///
/// `AppIconExportTests` renders each variant into
/// `Assets.xcassets/AppIcon.appiconset`, so re-run that test after changing
/// anything here (see the test for the command).
///
/// Uses raw palette colors rather than semantic tokens: each variant is a
/// fixed image and must not react to the environment's color scheme.
struct AppIconView: View {
    nonisolated enum Variant: String, CaseIterable, Sendable {
        case light, dark, tinted
    }

    static let canvasSize: CGFloat = 1024

    /// A point on the burn line, which is bright in every variant. The export
    /// test samples it to catch blank renders.
    static var lineProbePoint: CGPoint {
        CGPoint(x: (burnPoints[0].x + burnPoints[1].x) / 2, y: burnPoints[0].y)
    }

    let variant: Variant

    var body: some View {
        Canvas { context, _ in
            let colors = IconColors(variant: variant)
            drawBackground(context, colors)
            drawGrid(context, colors)
            drawVignette(context)
            drawBrackets(context, colors)
            drawBaseline(context, colors)
            drawBurnLine(context, colors)
            drawEndNode(context, colors)
        }
        .frame(width: Self.canvasSize, height: Self.canvasSize)
    }
}

// MARK: - Geometry

private extension AppIconView {
    static let canvasRect = CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize)

    /// The burn-down line: flat, drop, flat, drop, flat — ending at the node.
    static let burnPoints: [CGPoint] = [
        CGPoint(x: 204, y: 280),
        CGPoint(x: 364, y: 280),
        CGPoint(x: 444, y: 456),
        CGPoint(x: 556, y: 456),
        CGPoint(x: 636, y: 632),
        CGPoint(x: 796, y: 632),
    ]

    static var endPoint: CGPoint { burnPoints[burnPoints.count - 1] }

    static let baselineY: CGFloat = 760
    static let contentMinX: CGFloat = 178
    static let contentMaxX: CGFloat = 846

    static let lineWidth: CGFloat = 52
    static let gridSpacing: CGFloat = 64
    static let bracketInset: CGFloat = 128
    static let bracketArm: CGFloat = 96
    static let bracketWidth: CGFloat = 14
    static let nodeRadius: CGFloat = 52
    static let nodeRingRadius: CGFloat = 86

    static func diamond(center: CGPoint, radius: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: center.x, y: center.y - radius))
            path.addLine(to: CGPoint(x: center.x + radius, y: center.y))
            path.addLine(to: CGPoint(x: center.x, y: center.y + radius))
            path.addLine(to: CGPoint(x: center.x - radius, y: center.y))
            path.closeSubpath()
        }
    }
}

// MARK: - Drawing

private extension AppIconView {
    func drawBackground(_ context: GraphicsContext, _ colors: IconColors) {
        context.fill(
            Path(Self.canvasRect),
            with: .linearGradient(
                Gradient(colors: [colors.backgroundTop, colors.backgroundBottom]),
                startPoint: .zero,
                endPoint: CGPoint(x: Self.canvasSize, y: Self.canvasSize)
            )
        )
        // Warm halo behind the end node.
        context.fill(
            Path(Self.canvasRect),
            with: .radialGradient(
                Gradient(colors: [colors.halo, .clear]),
                center: Self.endPoint,
                startRadius: 0,
                endRadius: 320
            )
        )
    }

    func drawGrid(_ context: GraphicsContext, _ colors: IconColors) {
        let grid = Path { path in
            for offset in stride(from: Self.gridSpacing, to: Self.canvasSize, by: Self.gridSpacing) {
                path.move(to: CGPoint(x: offset, y: 0))
                path.addLine(to: CGPoint(x: offset, y: Self.canvasSize))
                path.move(to: CGPoint(x: 0, y: offset))
                path.addLine(to: CGPoint(x: Self.canvasSize, y: offset))
            }
        }
        context.stroke(grid, with: .color(colors.grid), lineWidth: 2)
    }

    func drawVignette(_ context: GraphicsContext) {
        context.fill(
            Path(Self.canvasRect),
            with: .radialGradient(
                Gradient(colors: [.clear, Color.Palette.black.opacity(0.65)]),
                center: CGPoint(x: Self.canvasSize / 2, y: Self.canvasSize / 2),
                startRadius: 220,
                endRadius: 740
            )
        )
    }

    func drawBrackets(_ context: GraphicsContext, _ colors: IconColors) {
        let near = Self.bracketInset
        let far = Self.canvasSize - Self.bracketInset
        let arm = Self.bracketArm
        let brackets = Path { path in
            // Top-left, top-right, bottom-right, bottom-left.
            path.addLines([CGPoint(x: near, y: near + arm), CGPoint(x: near, y: near), CGPoint(x: near + arm, y: near)])
            path.addLines([CGPoint(x: far - arm, y: near), CGPoint(x: far, y: near), CGPoint(x: far, y: near + arm)])
            path.addLines([CGPoint(x: far, y: far - arm), CGPoint(x: far, y: far), CGPoint(x: far - arm, y: far)])
            path.addLines([CGPoint(x: near + arm, y: far), CGPoint(x: near, y: far), CGPoint(x: near, y: far - arm)])
        }
        context.stroke(
            brackets,
            with: .color(colors.chrome),
            style: StrokeStyle(lineWidth: Self.bracketWidth, lineCap: .square, lineJoin: .miter)
        )
    }

    func drawBaseline(_ context: GraphicsContext, _ colors: IconColors) {
        let baseline = Path { path in
            path.move(to: CGPoint(x: Self.contentMinX, y: Self.baselineY))
            path.addLine(to: CGPoint(x: Self.contentMaxX, y: Self.baselineY))
        }
        context.stroke(
            baseline,
            with: .color(colors.baseline),
            style: StrokeStyle(lineWidth: 10, dash: [36, 20])
        )
    }

    func drawBurnLine(_ context: GraphicsContext, _ colors: IconColors) {
        let line = Path { $0.addLines(Self.burnPoints) }

        // Area under the line, fading toward the baseline.
        var area = line
        area.addLine(to: CGPoint(x: Self.endPoint.x, y: Self.baselineY))
        area.addLine(to: CGPoint(x: Self.burnPoints[0].x, y: Self.baselineY))
        area.closeSubpath()
        context.fill(
            area,
            with: .linearGradient(
                Gradient(colors: [colors.areaFill, .clear]),
                startPoint: CGPoint(x: 0, y: Self.burnPoints[0].y),
                endPoint: CGPoint(x: 0, y: Self.baselineY)
            )
        )

        let style = StrokeStyle(lineWidth: Self.lineWidth, lineCap: .square, lineJoin: .miter)

        // Neon glow, then the crisp stroke on top.
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 30))
            layer.stroke(line, with: .color(colors.glow), style: StrokeStyle(lineWidth: Self.lineWidth * 1.4, lineCap: .square, lineJoin: .miter))
        }
        context.stroke(line, with: .color(colors.line), style: style)
    }

    func drawEndNode(_ context: GraphicsContext, _ colors: IconColors) {
        let node = Self.diamond(center: Self.endPoint, radius: Self.nodeRadius)
        let ring = Self.diamond(center: Self.endPoint, radius: Self.nodeRingRadius)

        // Knock out the line inside the ring so it meets the ring's edge
        // like a circuit trace, then restore the halo tint over the cut-out.
        context.fill(ring, with: .color(colors.backgroundBottom))
        context.fill(ring, with: .color(colors.halo))

        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 26))
            layer.fill(node, with: .color(colors.node))
        }
        context.stroke(ring, with: .color(colors.node.opacity(0.8)), lineWidth: 10)
        context.fill(node, with: .color(colors.node))
    }
}

// MARK: - Colors

private struct IconColors {
    let backgroundTop: Color
    let backgroundBottom: Color
    let halo: Color
    let grid: Color
    let chrome: Color
    let baseline: Color
    let line: Color
    let glow: Color
    let areaFill: Color
    let node: Color

    init(variant: AppIconView.Variant) {
        typealias P = Color.Palette
        switch variant {
        case .light, .dark:
            backgroundTop = variant == .light ? P.charcoal : P.graphite
            backgroundBottom = variant == .light ? P.ink : P.black
            halo = P.pinkVibrant.opacity(0.22)
            grid = P.white.opacity(0.07)
            chrome = P.white.opacity(0.4)
            baseline = P.pinkVibrant.opacity(0.75)
            line = P.limeVibrant
            glow = P.limeVibrant.opacity(0.6)
            areaFill = P.limeVibrant.opacity(0.2)
            node = P.pinkVibrant
        case .tinted:
            // Grayscale on black: the system tints by luminance.
            backgroundTop = P.black
            backgroundBottom = P.black
            halo = P.white.opacity(0.1)
            grid = P.white.opacity(0.06)
            chrome = P.white.opacity(0.35)
            baseline = P.white.opacity(0.5)
            line = P.white
            glow = P.white.opacity(0.35)
            areaFill = P.white.opacity(0.14)
            node = P.white
        }
    }
}

// MARK: - Preview

#Preview {
    let scale: CGFloat = 0.18
    let side = AppIconView.canvasSize * scale
    HStack(spacing: 24) {
        ForEach(AppIconView.Variant.allCases, id: \.self) { variant in
            VStack {
                AppIconView(variant: variant)
                    .scaleEffect(scale)
                    .frame(width: side, height: side)
                    // Approximates the home-screen mask.
                    .clipShape(RoundedRectangle(cornerRadius: side * 0.2237, style: .continuous))
                Text(variant.rawValue)
            }
        }
    }
    .padding()
}
#endif
