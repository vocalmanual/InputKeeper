// 앱스토어 스크린샷 생성기 (2880×1800): swift AppStore/make_screenshots.swift <출력 폴더>
// 실제 메뉴 문구·구성 그대로 메뉴 막대 메뉴를 그려, 데스크톱 개인 정보 없이 앱 사용 모습을 보여 준다.
import Cocoa

let W: CGFloat = 2880, H: CGFloat = 1800, S: CGFloat = 2   // Retina 배율
let K: CGFloat = 1.5   // 메뉴를 실제보다 1.5배 크게 그려 잘 보이게
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

struct Item { var title: String; var check = false; var disabled = false; var sep = false; var sub = false; var key = ""; var hl = false }

func render(_ file: String, headline: String, sub: String, app: String, menu: [Item], submenu: [Item]? = nil) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: 0, y: H); ctx.scaleBy(x: S, y: -S)        // 위→아래 좌표, pt 단위
    let w = W / S, h = H / S
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)

    // 배경
    NSGradient(colors: [NSColor(srgbRed: 0.36, green: 0.45, blue: 0.99, alpha: 1),
                        NSColor(srgbRed: 0.16, green: 0.12, blue: 0.48, alpha: 1)])!
        .draw(in: NSRect(x: 0, y: 0, width: w, height: h), angle: 90)

    // 메뉴 막대
    NSColor.white.withAlphaComponent(0.22).setFill()
    NSRect(x: 0, y: 0, width: w, height: 30).fill()
    let barFont = NSFont.systemFont(ofSize: 14, weight: .semibold)
    func text(_ s: String, _ p: NSPoint, _ f: NSFont, _ c: NSColor) {
        NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: c]).draw(at: p)
    }
    text("", NSPoint(x: 20, y: 6), NSFont.systemFont(ofSize: 15), .white)
    text(app, NSPoint(x: 48, y: 6), barFont, .white)
    text("Mon 9:41 AM", NSPoint(x: w - 120, y: 6), NSFont.systemFont(ofSize: 14), .white)
    // InputKeeper 아이콘 (선택된 상태)
    let iconX = w - 300 * 1.5 - 24 + 14
    NSColor.white.withAlphaComponent(0.3).setFill()
    NSBezierPath(roundedRect: NSRect(x: iconX - 8, y: 3, width: 36, height: 24), xRadius: 5, yRadius: 5).fill()
    if let kb = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)?
        .withSymbolConfiguration(.init(pointSize: 15, weight: .medium)) {
        let tinted = NSImage(size: kb.size, flipped: false) { r in kb.draw(in: r); NSColor.white.set(); r.fill(using: .sourceAtop); return true }
        tinted.draw(in: NSRect(x: iconX, y: 8, width: kb.size.width, height: kb.size.height))
    }

    // 메뉴 그리기
    func drawMenu(_ items: [Item], at origin: NSPoint, width mw: CGFloat) -> [CGFloat] {
        let rowH: CGFloat = 24 * K, sepH: CGFloat = 11 * K, pad: CGFloat = 6 * K
        let total = items.reduce(pad * 2) { $0 + ($1.sep ? sepH : rowH) }
        let rect = NSRect(x: origin.x, y: origin.y, width: mw, height: total)
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow(); sh.shadowColor = NSColor.black.withAlphaComponent(0.35); sh.shadowBlurRadius = 24; sh.shadowOffset = .init(width: 0, height: -8); sh.set()
        NSColor(white: 0.97, alpha: 0.98).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10).fill()
        NSGraphicsContext.restoreGraphicsState()
        NSColor(white: 0, alpha: 0.12).setStroke()
        NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10).stroke()
        var y = origin.y + pad; var rows: [CGFloat] = []
        let f = NSFont.menuFont(ofSize: 14 * K)
        for it in items {
            rows.append(y)
            if it.sep {
                NSColor(white: 0, alpha: 0.12).setFill()
                NSRect(x: origin.x + 12 * K, y: y + 5 * K, width: mw - 24 * K, height: 1.5).fill()
                y += sepH; continue
            }
            var ink = it.disabled ? NSColor(white: 0, alpha: 0.38) : NSColor(white: 0.08, alpha: 1)
            if it.hl {
                NSColor(srgbRed: 0.20, green: 0.42, blue: 0.98, alpha: 1).setFill()
                NSBezierPath(roundedRect: NSRect(x: origin.x + 5 * K, y: y, width: mw - 10 * K, height: rowH), xRadius: 5 * K, yRadius: 5 * K).fill()
                ink = .white
            }
            if it.check { text("✓", NSPoint(x: origin.x + 12 * K, y: y + 3 * K), NSFont.systemFont(ofSize: 13 * K, weight: .bold), ink) }
            text(it.title, NSPoint(x: origin.x + 30 * K, y: y + 3 * K), f, ink)
            if it.sub { text("▸", NSPoint(x: origin.x + mw - 26 * K, y: y + 3 * K), NSFont.systemFont(ofSize: 13 * K), ink) }
            if !it.key.isEmpty { text(it.key, NSPoint(x: origin.x + mw - 48 * K, y: y + 3 * K), f, NSColor(white: 0, alpha: 0.45)) }
            y += rowH
        }
        return rows
    }
    let menuW: CGFloat = 300 * K, menuX = w - menuW - 24
    let rows = drawMenu(menu, at: NSPoint(x: menuX, y: 34), width: menuW)
    if let submenu, let i = menu.firstIndex(where: { $0.sub }) {
        _ = drawMenu(submenu, at: NSPoint(x: menuX - 360 * K + 4, y: rows[i] - 6 * K), width: 360 * K)
    }

    // 헤드라인
    let hf = NSFont.systemFont(ofSize: 64, weight: .bold)
    let para = NSMutableParagraphStyle(); para.lineSpacing = 6
    NSAttributedString(string: headline, attributes: [.font: hf, .foregroundColor: NSColor.white, .paragraphStyle: para])
        .draw(in: NSRect(x: 90, y: 560, width: 760, height: 260))
    NSAttributedString(string: sub, attributes: [.font: NSFont.systemFont(ofSize: 28, weight: .regular),
                                                 .foregroundColor: NSColor.white.withAlphaComponent(0.85), .paragraphStyle: para])
        .draw(in: NSRect(x: 92, y: 760, width: 640, height: 120))

    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(outDir)/\(file)"))
    print("저장: \(file)")
}

let base: [Item] = [
    Item(title: "Saved Rules", sub: true),
    Item(title: "Launch at Login", check: true),
    Item(title: "", sep: true),
    Item(title: "Quit InputKeeper", key: "⌘Q"),
]

render("01-per-app.png",
       headline: "Every app keeps\nits own input source.",
       sub: "Pick a default once. InputKeeper switches for you every time you come back to that app.",
       app: "Xcode",
       menu: [Item(title: "Default input source for Xcode", disabled: true),
              Item(title: "ABC", check: true, hl: true),
              Item(title: "2-Set Korean"),
              Item(title: "Hiragana"),
              Item(title: "Pinyin – Simplified"),
              Item(title: "None"),
              Item(title: "", sep: true)] + base)

render("02-saved-rules.png",
       headline: "Code in English.\nChat in your language.",
       sub: "See and manage all your rules from the menu bar. No Dock icon, no data collected.",
       app: "Messages",
       menu: [Item(title: "Default input source for Messages", disabled: true),
              Item(title: "ABC"),
              Item(title: "2-Set Korean", check: true),
              Item(title: "Hiragana"),
              Item(title: "Pinyin – Simplified"),
              Item(title: "None"),
              Item(title: "", sep: true),
              Item(title: "Saved Rules", sub: true, hl: true)] + Array(base.dropFirst()),
       submenu: [Item(title: "Mail → Hiragana   (click to remove)"),
                 Item(title: "Messages → 2-Set Korean   (click to remove)"),
                 Item(title: "Notes → Pinyin – Simplified   (click to remove)"),
                 Item(title: "Xcode → ABC   (click to remove)")])
