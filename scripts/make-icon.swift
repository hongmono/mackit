// 1024px 앱 아이콘 PNG를 그린다: swift scripts/make-icon.swift assets/AppIcon.png
// SF Symbols는 앱 아이콘에 쓸 수 없어서 모양을 직접 그린다.
import AppKit

func rgb(_ hex: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

let side: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(side), pixelsHigh: Int(side), bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// 배경: macOS 아이콘 격자(824pt 정사각, 모서리 185)
let bg = NSRect(x: 100, y: 100, width: 824, height: 824)
let bgPath = NSBezierPath(roundedRect: bg, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = rgb(0x000000, 0.3)
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.shadowBlurRadius = 24
shadow.set()
rgb(0x4F46E5).setFill()
bgPath.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(colors: [rgb(0x6366F1), rgb(0x4F46E5), rgb(0x0EA5A4)], atLocations: [0, 0.55, 1], colorSpace: .sRGB)!
    .draw(in: bgPath, angle: -60)

// 키캡: 아래 받침 + 윗면
let capBase = NSRect(x: 252, y: 238, width: 520, height: 520)
rgb(0xC7CCE0).setFill()
NSBezierPath(roundedRect: capBase, xRadius: 110, yRadius: 110).fill()
let capTop = NSRect(x: 252, y: 280, width: 520, height: 490)
let topPath = NSBezierPath(roundedRect: capTop, xRadius: 110, yRadius: 110)
NSGradient(starting: rgb(0xFFFFFF), ending: rgb(0xEEF0F8))!.draw(in: topPath, angle: -90)

// 바꾸기 화살표 두 개(위: 오른쪽, 아래: 왼쪽)
func arrow(y: CGFloat, toRight: Bool, color: NSColor) {
    let left: CGFloat = 352, right: CGFloat = 672, head: CGFloat = 70
    let p = NSBezierPath()
    p.lineWidth = 50
    p.lineCapStyle = .round
    p.lineJoinStyle = .round
    p.move(to: NSPoint(x: left, y: y))
    p.line(to: NSPoint(x: right, y: y))
    let tip = toRight ? right : left
    let back = toRight ? tip - head : tip + head
    p.move(to: NSPoint(x: back, y: y + head))
    p.line(to: NSPoint(x: tip, y: y))
    p.line(to: NSPoint(x: back, y: y - head))
    color.setStroke()
    p.stroke()
}
arrow(y: 605, toRight: true, color: rgb(0x4F46E5))
arrow(y: 445, toRight: false, color: rgb(0x0EA5A4))

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
