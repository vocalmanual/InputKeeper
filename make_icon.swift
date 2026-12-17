// InputKeeper 앱 아이콘 생성기: swift make_icon.swift <출력.png>
// 남색 그라데이션 배경 위에 "가"/"A" 두 키캡이 겹쳐 있는 1024×1024 PNG를 만든다.
import Cocoa

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// 배경: macOS 아이콘 격자에 맞춘 둥근 사각형 (824pt, 여백 100)
let bgRect = NSRect(x: 100, y: 100, width: 824, height: 824)
let bg = NSBezierPath(roundedRect: bgRect, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowBlurRadius = 28
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.set()
NSColor.black.setFill(); bg.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(colors: [NSColor(srgbRed: 0.33, green: 0.42, blue: 0.98, alpha: 1),
                    NSColor(srgbRed: 0.20, green: 0.16, blue: 0.62, alpha: 1)])!
    .draw(in: bg, angle: -90)

func keycap(_ rect: NSRect, _ text: String, fill: NSColor, ink: NSColor) {
    let r: CGFloat = 70
    // 키캡 아래쪽 두께
    let base = NSBezierPath(roundedRect: rect.offsetBy(dx: 0, dy: -22), xRadius: r, yRadius: r)
    fill.blended(withFraction: 0.28, of: .black)!.setFill(); base.fill()
    let top = NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r)
    fill.setFill(); top.fill()

    let font = NSFont.systemFont(ofSize: rect.height * 0.56, weight: .bold)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]
    let s = NSAttributedString(string: text, attributes: attrs)
    let b = s.size()
    s.draw(at: NSPoint(x: rect.midX - b.width / 2, y: rect.midY - b.height / 2 + font.descender * -0.15))
}

let cap: CGFloat = 380
// 뒤 키캡 "A" (오른쪽 위), 앞 키캡 "가" (왼쪽 아래)
keycap(NSRect(x: 450, y: 430, width: cap, height: cap), "A",
       fill: NSColor(srgbRed: 0.80, green: 0.85, blue: 1.0, alpha: 1),
       ink: NSColor(srgbRed: 0.22, green: 0.22, blue: 0.55, alpha: 1))
keycap(NSRect(x: 200, y: 230, width: cap, height: cap), "가",
       fill: .white,
       ink: NSColor(srgbRed: 0.20, green: 0.16, blue: 0.62, alpha: 1))

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("아이콘 저장: \(out)")
