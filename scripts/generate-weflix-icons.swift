#!/usr/bin/env swift
//
// Generate the WeFlix app icons from the mark in the asset catalog.
//
// The icon is the WeFlix mark on the deep blue icon field — `weFlixIconField`
// in iosApp/iosApp/Theme/Colors.swift — and this script writes every place
// that icon ships from:
//
//   * iosApp/iosApp/Assets.xcassets/AppIcon.appiconset/appicon-1024x1024.png,
//     the iOS home screen and App Store icon
//   * the tvOS TVAppIcon.brandassets "App Icon" and "App Icon - App Store"
//     imagestacks, each as an opaque field layer plus a transparent mark layer
//
// The mark is read from WeFlixMark.imageset, the same asset the tvOS setup
// card draws, so the card's picture of the icon and the real icon cannot
// drift apart. It covers `markFraction` of the tile height, which is the share
// of its height the setup card draws the mark at.
//
// Usage: scripts/generate-weflix-icons.swift     (from the repository root)

import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let catalog = "iosApp/iosApp/Assets.xcassets"
let brandAssets = "\(catalog)/TVAppIcon.brandassets"
/// The square WeFlix mark, white on transparency.
let markSource = "\(catalog)/WeFlixMark.imageset/weflix-mark.png"

/// `weFlixIconField` in Theme/Colors.swift.
let fieldRed = 1.0 / 255.0
let fieldGreen = 13.0 / 255.0
let fieldBlue = 159.0 / 255.0

/// Share of the tile height the mark covers. `SetupAppIcon` in
/// DesignSystem/Marquee/MarqueeTV.swift draws it at 84% of its tile.
let markFraction = 0.84

guard FileManager.default.fileExists(atPath: markSource) else {
    FileHandle.standardError.write(Data("""
    Cannot find \(markSource).
    Run this from the repository root: scripts/generate-weflix-icons.swift

    """.utf8))
    exit(1)
}

func loadImage(_ path: String) -> CGImage {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let source = CGImageSourceCreateWithURL(url, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        fatalError("cannot read \(path)")
    }
    return image
}

func write(_ image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let destination = CGImageDestinationCreateWithURL(
        url, UTType.png.identifier as CFString, 1, nil
    ) else {
        fatalError("cannot write \(path)")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        fatalError("cannot finalize \(path)")
    }
    print("wrote \(path)")
}

/// A tile of `width` x `height` with the mark centred at `markFraction` of its
/// height. `opaque` fills the deep blue field and drops the alpha channel; the
/// layered tvOS mark is drawn on transparency instead.
func iconTile(width: Int, height: Int, opaque: Bool, mark: CGImage) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let alpha = opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: alpha.rawValue
    ) else {
        fatalError("no context for \(width)x\(height)")
    }

    let tileWidth = CGFloat(width)
    let tileHeight = CGFloat(height)

    context.interpolationQuality = .high
    context.setAllowsAntialiasing(true)

    if opaque {
        context.setFillColor(red: fieldRed, green: fieldGreen, blue: fieldBlue, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: tileWidth, height: tileHeight))
    }

    let side = (tileHeight * markFraction).rounded()
    context.draw(
        mark,
        in: CGRect(
            x: ((tileWidth - side) / 2).rounded(),
            y: ((tileHeight - side) / 2).rounded(),
            width: side,
            height: side
        )
    )

    guard let image = context.makeImage() else { fatalError("no image for \(width)x\(height)") }
    return image
}

let mark = loadImage(markSource)
print("mark: \(mark.width)x\(mark.height) from \(markSource)")

// iOS home screen and App Store icon: one opaque 1024 pt tile.
write(
    iconTile(width: 1024, height: 1024, opaque: true, mark: mark),
    to: "\(catalog)/AppIcon.appiconset/appicon-1024x1024.png"
)

// tvOS home screen icon: opaque field (Layer0) + transparent mark (Layer1).
write(
    iconTile(width: 400, height: 240, opaque: true, mark: mark),
    to: "\(brandAssets)/App Icon.imagestack/Layer0.imagestacklayer/Content.imageset/TVAppIconBG.png"
)
write(
    iconTile(width: 800, height: 480, opaque: true, mark: mark),
    to: "\(brandAssets)/App Icon.imagestack/Layer0.imagestacklayer/Content.imageset/TVAppIconBG 1.png"
)
write(
    iconTile(width: 400, height: 240, opaque: false, mark: mark),
    to: "\(brandAssets)/App Icon.imagestack/Layer1.imagestacklayer/Content.imageset/TVAppIcon.png"
)
write(
    iconTile(width: 800, height: 480, opaque: false, mark: mark),
    to: "\(brandAssets)/App Icon.imagestack/Layer1.imagestacklayer/Content.imageset/x2TVAppIcon.png"
)

// tvOS App Store icon: the same two layers at 1280x768.
write(
    iconTile(width: 1280, height: 768, opaque: true, mark: mark),
    to: "\(brandAssets)/App Icon - App Store.imagestack/Layer0.imagestacklayer/Content.imageset/Content.png"
)
write(
    iconTile(width: 1280, height: 768, opaque: false, mark: mark),
    to: "\(brandAssets)/App Icon - App Store.imagestack/Layer1.imagestacklayer/Content.imageset/Content.png"
)

