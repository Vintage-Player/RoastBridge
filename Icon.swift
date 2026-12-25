import AppKit
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        let t = NSAffineTransform()
        t.scale(by: CGFloat(n)/1024)
        t.concat()
        let box = NSBezierPath(roundedRect: NSRect(x: 86,y: 86,width: 852,height: 852), xRadius: 192,yRadius: 192)
        NSGradient(starting: NSColor(srgbRed: 0.19,green: 0.13,blue: 0.12,alpha: 1), ending: NSColor(srgbRed: 0.35,green: 0.2,blue: 0.14,alpha: 1))!.draw(in: box, angle: 75)
        let bean = NSBezierPath(ovalIn: NSRect(x: 310,y: 218,width: 404,height: 588))
        var rotate = AffineTransform()
        rotate.translate(x: 512,y: 512)
        rotate.rotate(byDegrees: -35)
        rotate.translate(x: -512,y: -512)
        bean.transform(using: rotate)
        NSColor(srgbRed: 0.96,green: 0.51,blue: 0.24,alpha: 1).setFill()
        bean.fill()
        let wave = NSBezierPath()
        wave.move(to: NSPoint(x: 189,y: 512))
        for (x,y) in [(380,512),(458,640),(558,384),(644,512),(835,512)] { wave.line(to: NSPoint(x: x,y: y)) }
        wave.lineJoinStyle = .round
        wave.lineCapStyle = .round
        wave.lineWidth = 52
        NSColor.white.setStroke()
        wave.stroke()
        let name = "build/RoastBridge.iconset/icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: name))
    }
}
