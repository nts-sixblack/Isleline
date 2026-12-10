import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
}

func gradient(_ colors: [CGColor]) -> CGGradient {
    CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: nil)!
}

func draw(size: Int) -> CGImage {
    let canvas = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                           space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    canvas.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    let face = CGPath(roundedRect: CGRect(x: 104, y: 104, width: 816, height: 816),
                      cornerWidth: 185, cornerHeight: 185, transform: nil)
    canvas.saveGState()
    canvas.setShadow(offset: CGSize(width: 0, height: -16), blur: 36, color: rgb(0.03, 0.08, 0.09, 0.42))
    canvas.setFillColor(rgb(0.06, 0.12, 0.14))
    canvas.addPath(face)
    canvas.fillPath()
    canvas.restoreGState()
    canvas.saveGState()
    canvas.addPath(face)
    canvas.clip()
    canvas.drawLinearGradient(gradient([rgb(0.19, 0.35, 0.34), rgb(0.05, 0.12, 0.15), rgb(0.036, 0.072, 0.095)]),
                              start: CGPoint(x: 230, y: 930), end: CGPoint(x: 790, y: 114), options: [])
    canvas.drawRadialGradient(gradient([rgb(0.46, 0.94, 0.76, 0.21), rgb(0.46, 0.94, 0.76, 0)]),
                              startCenter: CGPoint(x: 460, y: 727), startRadius: 24,
                              endCenter: CGPoint(x: 460, y: 727), endRadius: 457, options: [])
    canvas.restoreGState()
    canvas.setStrokeColor(rgb(0.63, 0.90, 0.81, 0.25))
    canvas.setLineWidth(5)
    canvas.addPath(face)
    canvas.strokePath()

    let island = CGPath(roundedRect: CGRect(x: 216, y: 387, width: 592, height: 250),
                        cornerWidth: 124, cornerHeight: 124, transform: nil)
    canvas.saveGState()
    canvas.setShadow(offset: CGSize(width: 0, height: -12), blur: 34, color: rgb(0.03, 0.08, 0.09, 0.66))
    canvas.setFillColor(rgb(0.77, 0.99, 0.89))
    canvas.addPath(island)
    canvas.fillPath()
    canvas.restoreGState()
    canvas.saveGState()
    canvas.addPath(island)
    canvas.clip()
    canvas.drawLinearGradient(gradient([rgb(0.78, 0.99, 0.88), rgb(0.41, 0.81, 0.72)]),
                              start: CGPoint(x: 397, y: 648), end: CGPoint(x: 611, y: 369), options: [])
    canvas.restoreGState()

    canvas.setFillColor(rgb(0.071, 0.20, 0.20))
    for (x, height) in [(334.0, 70.0), (405, 116), (476, 164), (547, 116), (618, 70)] {
        let bar = CGRect(x: x + 14, y: 512 - height / 2, width: 32, height: height)
        canvas.addPath(CGPath(roundedRect: bar, cornerWidth: 16, cornerHeight: 16, transform: nil))
        canvas.fillPath()
    }
    return canvas.makeImage()!
}

for pixels in [16, 32, 64, 128, 256, 512, 1024] {
    let url = folder.appendingPathComponent("icon-\(pixels).png")
    let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(output, draw(size: pixels), nil)
    precondition(CGImageDestinationFinalize(output))
}

if CommandLine.arguments.count == 3 {
    let glyphFolder = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
    for scale in 1...3 {
        let glyph = CGContext(data: nil, width: 20 * scale, height: 18 * scale, bitsPerComponent: 8,
                              bytesPerRow: 0, space: colorSpace,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        glyph.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
        glyph.setFillColor(rgb(0, 0, 0))
        glyph.addPath(CGPath(roundedRect: CGRect(x: 1, y: 4.5, width: 18, height: 9),
                             cornerWidth: 4.5, cornerHeight: 4.5, transform: nil))
        glyph.fillPath()
        glyph.setBlendMode(.clear)
        for (index, height) in [2.0, 3.5, 5.5, 3.5, 2.0].enumerated() {
            let bar = CGRect(x: 5.2 + CGFloat(index) * 2.1, y: 9 - height / 2, width: 1.2, height: height)
            glyph.addPath(CGPath(roundedRect: bar, cornerWidth: 0.6, cornerHeight: 0.6, transform: nil))
            glyph.fillPath()
        }
        let url = glyphFolder.appendingPathComponent("glyph-\(scale)x.png")
        let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(output, glyph.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(output))
    }
}
