// Renders the Daily Frame app icon at 1024×1024 as a PNG.
//
// A framed photo on a vibrant gradient: the "frame" is the icon body, a white
// mat holds a little sunrise-over-mountains scene — a daily wallpaper, framed.
//
// Usage:  swift Tools/RenderIcon.swift [output.png]
// Pure CoreGraphics + ImageIO so it runs headless with Command Line Tools.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let dimension = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
let space = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil, width: dimension, height: dimension,
    bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("Could not create context") }

func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: space,
            components: [CGFloat(r / 255), CGFloat(g / 255), CGFloat(b / 255), CGFloat(a)])!
}
func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}
func gradient(_ colors: [CGColor]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
}

// CoreGraphics origin is bottom-left.
ctx.clear(CGRect(x: 0, y: 0, width: dimension, height: dimension))

// 1) Icon body ("frame") — squircle with a diagonal gradient.
let body = CGRect(x: 96, y: 96, width: 832, height: 832)
ctx.saveGState()
ctx.addPath(rounded(body, 188))
ctx.clip()
ctx.drawLinearGradient(
    gradient([rgb(37, 99, 235), rgb(147, 51, 234)]),
    start: CGPoint(x: body.minX, y: body.maxY),
    end: CGPoint(x: body.maxX, y: body.minY),
    options: [])
ctx.restoreGState()

// 2) White mat with a soft drop shadow.
let mat = CGRect(x: 178, y: 178, width: 668, height: 668)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 34, color: rgb(0, 0, 0, 0.28))
ctx.addPath(rounded(mat, 132))
ctx.setFillColor(rgb(255, 255, 255))
ctx.fillPath()
ctx.restoreGState()

// 3) The framed picture: a sunrise over mountains.
let pic = CGRect(x: 226, y: 226, width: 572, height: 572)
ctx.saveGState()
ctx.addPath(rounded(pic, 96))
ctx.clip()

// Sky gradient (top → warm horizon).
ctx.drawLinearGradient(
    gradient([rgb(174, 224, 255), rgb(255, 226, 178)]),
    start: CGPoint(x: pic.midX, y: pic.maxY),
    end: CGPoint(x: pic.midX, y: pic.minY),
    options: [])

// Sun.
let sunR: CGFloat = 82
let sun = CGPoint(x: pic.minX + 392, y: pic.minY + 392)
ctx.setFillColor(rgb(255, 178, 32))
ctx.fillEllipse(in: CGRect(x: sun.x - sunR, y: sun.y - sunR, width: sunR * 2, height: sunR * 2))

func ridge(_ points: [CGPoint], color: CGColor) {
    ctx.beginPath()
    ctx.move(to: CGPoint(x: pic.minX, y: pic.minY))
    for p in points { ctx.addLine(to: p) }
    ctx.addLine(to: CGPoint(x: pic.maxX, y: pic.minY))
    ctx.closePath()
    ctx.setFillColor(color)
    ctx.fillPath()
}

// Back ridge (lighter, taller).
ridge([
    CGPoint(x: pic.minX, y: pic.minY + 196),
    CGPoint(x: pic.minX + 196, y: pic.minY + 330),
    CGPoint(x: pic.minX + 372, y: pic.minY + 168),
    CGPoint(x: pic.maxX, y: pic.minY + 286),
], color: rgb(124, 156, 191))

// Front ridge (darker, in front).
ridge([
    CGPoint(x: pic.minX, y: pic.minY + 132),
    CGPoint(x: pic.minX + 250, y: pic.minY + 300),
    CGPoint(x: pic.minX + 452, y: pic.minY + 150),
    CGPoint(x: pic.maxX, y: pic.minY + 246),
], color: rgb(51, 92, 129))

ctx.restoreGState()

// Write PNG.
guard let image = ctx.makeImage() else { fatalError("Could not render image") }
let url = URL(fileURLWithPath: output)
guard let dest = CGImageDestinationCreateWithURL(
    url as CFURL, UTType.png.identifier as CFString, 1, nil
) else { fatalError("Could not create destination") }
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("Could not write PNG") }
print("Wrote \(output)")
