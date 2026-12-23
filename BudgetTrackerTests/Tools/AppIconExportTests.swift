@testable import BudgetTracker
import SwiftUI
import Testing
import UIKit

/// Renders every `AppIconView` variant into `Assets.xcassets/AppIcon.appiconset`.
///
/// Skipped unless `APP_ICON_DIR` names the output folder, so normal test runs
/// never touch the asset catalog. Run `scripts/render-app-icon.sh` to regenerate.
@MainActor
@Suite(.enabled(if: appIconOutputDirectory != nil))
struct AppIconExportTests {
    /// `ImageRenderer` occasionally captures the icon's `Canvas` before it has
    /// drawn, producing a blank image; retry rather than write one.
    private static let maxAttempts = 5

    @Test(arguments: AppIconView.Variant.allCases)
    func exportAppIcon(variant: AppIconView.Variant) async throws {
        let outputDirectory = try #require(appIconOutputDirectory)

        for _ in 1...Self.maxAttempts {
            let image = try render(variant)
            if try isDrawn(image) {
                let png = try #require(UIImage(cgImage: image).pngData())
                try png.write(to: outputDirectory.appending(path: "AppIcon-\(variant.rawValue).png"))
                return
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        Issue.record("\(variant) rendered blank \(Self.maxAttempts) times; nothing was written")
    }

    /// Renders the variant into an RGB image without alpha: App Store icons
    /// must not have an alpha channel, and `ImageRenderer` always emits one.
    private func render(_ variant: AppIconView.Variant) throws -> CGImage {
        let renderer = ImageRenderer(content: AppIconView(variant: variant))
        renderer.scale = 1
        renderer.isOpaque = true
        let rendered = try #require(renderer.cgImage)

        let side = Int(AppIconView.canvasSize)
        let context = try #require(CGContext(
            data: nil,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        context.draw(rendered, in: CGRect(x: 0, y: 0, width: side, height: side))
        return try #require(context.makeImage())
    }

    /// Whether the burn line was drawn: its probe pixel is bright in every
    /// variant, while a blank render is black there.
    private func isDrawn(_ image: CGImage) throws -> Bool {
        let data = try #require(image.dataProvider?.data as Data?)
        let probe = AppIconView.lineProbePoint
        let offset = Int(probe.y) * image.bytesPerRow + Int(probe.x) * image.bitsPerPixel / 8
        let brightest = max(data[offset], data[offset + 1], data[offset + 2])
        return brightest > 200
    }
}

/// Where the export writes its PNGs, passed in by `scripts/render-app-icon.sh`.
nonisolated private let appIconOutputDirectory: URL? = ProcessInfo.processInfo.environment["APP_ICON_DIR"]
    .map { URL(filePath: $0, directoryHint: .isDirectory) }
