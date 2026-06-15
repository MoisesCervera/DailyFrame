// Renders the installer-window background for DailyFrame.dmg.
//
// It draws the title, an instruction, and a right-pointing arrow. The app icon
// and the Applications folder are placed by Finder on top of this image (see
// Tools/make-dmg.sh), so the background only provides the guidance + arrow.
//
// Usage:  swift Tools/RenderDMGBackground.swift [output.png]
// Rendered at 2× with 144 DPI so it stays crisp on Retina displays.

import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "dmg-bg.png"

// Logical points. The image is intentionally taller than the window's content
// area (≈400 pt) so it always fills the window — the extra bottom is clipped,
// never leaving a white gap. Rendered at 2× for Retina.
let width = 600.0, height = 460.0
let scale = 2.0
let space = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil, width: Int(width * scale), height: Int(height * scale),
    bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("Could not create context") }
ctx.scaleBy(x: scale, y: scale)

func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: space,
            components: [CGFloat(r / 255), CGFloat(g / 255), CGFloat(b / 255), CGFloat(a)])!
}

// Background: soft vertical gradient (top white → bottom light gray).
ctx.saveGState()
ctx.addRect(CGRect(x: 0, y: 0, width: width, height: height))
ctx.clip()
ctx.drawLinearGradient(
    CGGradient(colorsSpace: space,
               colors: [rgb(255, 255, 255), rgb(238, 241, 246)] as CFArray, locations: nil)!,
    start: CGPoint(x: 0, y: height), end: CGPoint(x: 0, y: 0), options: [])
ctx.restoreGState()

// Centered text helper (CoreGraphics origin is bottom-left; `y` is the baseline).
func text(_ string: String, font fontName: String, size: CGFloat, color: CGColor, y: CGFloat) {
    let font = CTFontCreateWithName(fontName as CFString, size, nil)
    let attrs: [CFString: Any] = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: color]
    let attributed = CFAttributedStringCreate(nil, string as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attributed)
    var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
    let advance = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
    ctx.saveGState()
    ctx.textMatrix = .identity
    ctx.translateBy(x: (width - advance) / 2, y: y)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

// Title + instruction near the top (clear of the title bar).
text("Install Daily Frame", font: "HelveticaNeue-Bold", size: 26, color: rgb(31, 36, 48), y: height - 60)
text("Drag the app onto the Applications folder",
     font: "HelveticaNeue", size: 15, color: rgb(107, 114, 128), y: height - 90)

// Arrow pointing from the app (left) to Applications (right), centered on the
// icon row. Finder positions the icons with their centers at y = 200 from the
// top, i.e. y = height − 200 from the bottom here.
let arrowY = height - 200
ctx.setFillColor(rgb(124, 58, 237))
ctx.beginPath()
ctx.move(to: CGPoint(x: 250, y: arrowY - 9))
ctx.addLine(to: CGPoint(x: 326, y: arrowY - 9))
ctx.addLine(to: CGPoint(x: 326, y: arrowY - 24))
ctx.addLine(to: CGPoint(x: 364, y: arrowY))
ctx.addLine(to: CGPoint(x: 326, y: arrowY + 24))
ctx.addLine(to: CGPoint(x: 326, y: arrowY + 9))
ctx.addLine(to: CGPoint(x: 250, y: arrowY + 9))
ctx.closePath()
ctx.fillPath()

// Write PNG at 144 DPI (so 1200×800 px maps to 600×400 pt).
guard let image = ctx.makeImage() else { fatalError("Could not render image") }
let url = URL(fileURLWithPath: output)
guard let dest = CGImageDestinationCreateWithURL(
    url as CFURL, UTType.png.identifier as CFString, 1, nil
) else { fatalError("Could not create destination") }
let props: [CFString: Any] = [
    kCGImagePropertyDPIWidth: 144, kCGImagePropertyDPIHeight: 144,
]
CGImageDestinationAddImage(dest, image, props as CFDictionary)
guard CGImageDestinationFinalize(dest) else { fatalError("Could not write PNG") }
print("Wrote \(output)")
