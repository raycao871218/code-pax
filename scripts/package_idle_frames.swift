import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Package approved 3x2 idle sheets without redrawing the expressions.
for (character, prefix, offsets) in [
    ("codex", "CodePax", [0, 0, 0, 0, 0, 0]),
    ("claude", "Claude", [0, 7, 13, 0, 7, 12])
] {
    let source = URL(fileURLWithPath: "design/brand/animation/\(character)-idle-sheet-v1.png")
    let input = CGImageSourceCreateWithURL(source as CFURL, nil)!
    let sheet = CGImageSourceCreateImageAtIndex(input, 0, nil)!
    precondition(sheet.width == 1536 && sheet.height == 1024)
    for index in 0..<6 {
        // Use the same resting drawing at either end to avoid a loop seam.
        let cell = index == 5 ? 0 : index
        let crop = sheet.cropping(to: CGRect(x: cell % 3 * 512, y: cell / 3 * 512, width: 512, height: 512))!
        let context = CGContext(data: nil, width: 320, height: 320, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.interpolationQuality = .high
        // Claude's generated columns drift left: register the opaque silhouette
        // to the first frame before resizing, rather than moving the view at runtime.
        context.draw(crop, in: CGRect(x: Double(offsets[cell]) * 320 / 512, y: 0, width: 320, height: 320))
        let name = "\(prefix)Idle\(index)"
        let directory = URL(fileURLWithPath: "CodePax/Assets.xcassets/\(name).imageset")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let output = CGImageDestinationCreateWithURL(directory.appendingPathComponent("\(name).png") as CFURL,
                                                    UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(output, context.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(output))
        let metadata: [String: Any] = ["images": [["filename": "\(name).png", "idiom": "universal"]],
                                       "info": ["author": "xcode", "version": 1]]
        try JSONSerialization.data(withJSONObject: metadata, options: [.prettyPrinted, .sortedKeys])
            .write(to: directory.appendingPathComponent("Contents.json"))
        print("Packaged \(name)")
    }
}
