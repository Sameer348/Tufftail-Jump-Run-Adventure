// Puts pictures side by side for a quick look: swift tool/Sheet.swift out.png a.png b.png ...
import AppKit
let a = CommandLine.arguments, h = 1100.0
let ims = a.dropFirst(2).map { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: $0)))!.cgImage! }
let ws = ims.map { Double($0.width) * h / Double($0.height) }
let c = CGContext(data: nil, width: Int(ws.reduce(0, +)), height: Int(h), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
var x = 0.0
for (i, m) in ims.enumerated() { c.draw(m, in: CGRect(x: x, y: 0, width: ws[i], height: h)); x += ws[i] }
try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
