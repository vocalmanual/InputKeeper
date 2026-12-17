// InputKeeper 앱 아이콘 생성기: swift make_icon.swift <출력.png>
// 남색 그라데이션 배경 위에 여러 언어 문자(A · あ · 文 · 가) 키캡 2×2를 그린 1024×1024 PNG.
// 한 개(A)만 흰색으로 눌린 듯 강조해 "앱마다 고른 입력기를 지켜 준다"는 뜻을 담았다.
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
let deep = NSColor(srgbRed: 0.20, green: 0.16, blue: 0.62, alpha: 1)
NSGradient(colors: [NSColor(srgbRed: 0.36, green: 0.45, blue: 0.99, alpha: 1), deep])!
    .draw(in: bg, angle: -90)

func font(_ name: String, _ size: CGFloat) -> NSFont {
    NSFont(name: name, size: size) ?? .systemFont(ofSize: size, weight: .bold)
}

func keycap(_ rect: NSRect, _ text: String, font f: NSFont, fill: NSColor, ink: NSColor, pressed: Bool) {
    let r: CGFloat = 58
    let depth: CGFloat = pressed ? 8 : 20
    let top = rect.offsetBy(dx: 0, dy: pressed ? -12 : 0)
    // 키캡 아래쪽 두께
    let base = NSBezierPath(roundedRect: top.offsetBy(dx: 0, dy: -depth), xRadius: r, yRadius: r)
    fill.blended(withFraction: 0.32, of: .black)!.setFill(); base.fill()
    let face = NSBezierPath(roundedRect: top, xRadius: r, yRadius: r)
    fill.setFill(); face.fill()

    let s = NSAttributedString(string: text, attributes: [.font: f, .foregroundColor: ink])
    let b = s.boundingRect(with: .zero, options: [.usesDeviceMetrics])
    s.draw(at: NSPoint(x: top.midX - b.width / 2 - b.minX, y: top.midY - b.height / 2 - b.minY))
}

let cap: CGFloat = 300, gap: CGFloat = 44
let x0 = (size - cap * 2 - gap) / 2, y0 = (size - cap * 2 - gap) / 2 - 6
let glyph: CGFloat = 175
let soft = NSColor(srgbRed: 0.78, green: 0.83, blue: 1.0, alpha: 1)
let softInk = NSColor(srgbRed: 0.27, green: 0.27, blue: 0.62, alpha: 1)

// 위: A(강조) · あ / 아래: 文 · 가
keycap(NSRect(x: x0, y: y0 + cap + gap, width: cap, height: cap), "A",
       font: .systemFont(ofSize: glyph * 1.08, weight: .heavy), fill: .white, ink: deep, pressed: true)
keycap(NSRect(x: x0 + cap + gap, y: y0 + cap + gap, width: cap, height: cap), "あ",
       font: font("HiraginoSans-W6", glyph), fill: soft, ink: softInk, pressed: false)
keycap(NSRect(x: x0, y: y0, width: cap, height: cap), "文",
       font: font("PingFangSC-Semibold", glyph), fill: soft, ink: softInk, pressed: false)
keycap(NSRect(x: x0 + cap + gap, y: y0, width: cap, height: cap), "가",
       font: font("AppleSDGothicNeo-Bold", glyph), fill: soft, ink: softInk, pressed: false)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("아이콘 저장: \(out)")
