// InputKeeper — 앱으로 돌아올 때마다 그 앱에 지정해 둔 입력기(한글/영어 등)로 자동 전환하는 메뉴 막대 앱
import Cocoa
import Carbon
import ServiceManagement

/// 메뉴 문구 번역 (Resources/*.lproj/Localizable.strings, 없으면 영어 원문)
func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }

// MARK: - 입력 소스 유틸

struct InputSource {
    let id: String
    let name: String
    let ref: TISInputSource

    // 입력 소스 목록은 거의 바뀌지 않으므로 캐시해 두고,
    // 시스템 설정에서 입력기를 추가/삭제했을 때만 다시 읽는다.
    private static var cache: [InputSource]?
    private static var byID: [String: InputSource] = [:]

    static func all() -> [InputSource] {
        if let c = cache { return c }
        let list = load()
        cache = list
        byID = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return list
    }

    static func invalidate() { cache = nil; byID = [:] }

    private static func load() -> [InputSource] {
        let filter = [kTISPropertyInputSourceIsSelectCapable as String: true,
                      kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] else { return [] }
        return list.compactMap { src in
            guard let id = prop(src, kTISPropertyInputSourceID),
                  let name = prop(src, kTISPropertyLocalizedName) else { return nil }
            // 한글 입력기 안의 세부 모드(로마자 등)는 제외하고 보통 쓰는 것만
            if let type = prop(src, kTISPropertyInputSourceType),
               type != (kTISTypeKeyboardLayout as String),
               type != (kTISTypeKeyboardInputMode as String) { return nil }
            return InputSource(id: id, name: name, ref: src)
        }
    }

    static func find(id: String) -> InputSource? {
        _ = all()
        if let s = byID[id] { return s }
        // 캐시에 없으면 목록이 바뀌었을 수 있으니 한 번만 새로 읽어 본다
        invalidate(); _ = all()
        return byID[id]
    }

    static func currentID() -> String? {
        guard let src = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return prop(src, kTISPropertyInputSourceID)
    }

    /// 전환을 시도하고, 재시도가 필요하면 `stillWanted`가 true일 때만 한 번 더 시도한다.
    static func select(id: String, stillWanted: @escaping () -> Bool = { true }) {
        if currentID() == id { return }
        guard let target = find(id: id) else { return }
        TISSelectInputSource(target.ref)
        // macOS에서 한글(CJK) 입력기 전환이 가끔 씹히는 버그가 있어 한 번 더 확인 후 재시도
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            if stillWanted(), currentID() != id { TISSelectInputSource(target.ref) }
        }
    }

    private static func prop(_ src: TISInputSource, _ key: CFString) -> String? {
        guard let ptr = TISGetInputSourceProperty(src, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(ptr).takeUnretainedValue() as String
    }
}

// MARK: - 규칙 저장 (번들ID → 입력소스ID)

final class Rules {
    private let key = "rules"
    private let namesKey = "appNames"
    private let defaults = UserDefaults.standard

    // 앱 전환마다 UserDefaults를 읽지 않도록 메모리에 들고 있고, 바뀔 때만 저장
    private(set) var map: [String: String]
    private(set) var appNames: [String: String]

    init() {
        map = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        appNames = defaults.dictionary(forKey: namesKey) as? [String: String] ?? [:]
    }

    func set(_ bundleID: String, appName: String, source: String?) {
        map[bundleID] = source
        appNames[bundleID] = source == nil ? nil : appName
        defaults.set(map, forKey: key)
        defaults.set(appNames, forKey: namesKey)
    }
}

// MARK: - 앱

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let rules = Rules()
    var lastExternalApp: NSRunningApplication?
    private var pendingSwitch: DispatchWorkItem?

    func applicationDidFinishLaunching(_ note: Notification) {
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "InputKeeper")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)

        // 시스템 설정에서 입력기를 추가/삭제하면 캐시 비우기
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String),
            object: nil, queue: .main) { _ in InputSource.invalidate() }

        if let front = NSWorkspace.shared.frontmostApplication { lastExternalApp = front }

        // `open InputKeeper.app --args --register-login` 으로 실행하면 로그인 항목에 등록
        if CommandLine.arguments.contains("--register-login"), SMAppService.mainApp.status != .enabled {
            try? SMAppService.mainApp.register()
        }
    }

    @objc func appActivated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let bid = app.bundleIdentifier else { return }
        if bid != Bundle.main.bundleIdentifier { lastExternalApp = app }

        // 빠르게 앱을 오갈 때 이전 앱의 전환 예약이 뒤늦게 실행되지 않도록 취소
        pendingSwitch?.cancel()
        pendingSwitch = nil
        guard let source = rules.map[bid] else { return }
        apply(source, for: app)
    }

    /// 창 포커스가 자리 잡을 시간을 살짝 준 뒤, 그 앱이 여전히 맨 앞일 때만 전환
    private func apply(_ source: String, for app: NSRunningApplication, delay: Double = 0.05) {
        let pid = app.processIdentifier
        let stillFront = { NSWorkspace.shared.frontmostApplication?.processIdentifier == pid }
        let work = DispatchWorkItem { [weak self] in
            guard stillFront() else { return }
            InputSource.select(id: source, stillWanted: stillFront)
            self?.pendingSwitch = nil
        }
        pendingSwitch = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // 메뉴는 열 때마다 새로 그림 (입력 소스 목록은 캐시 사용)
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let sources = InputSource.all()
        let nameOf = { (id: String) in InputSource.find(id: id)?.name ?? id }
        let map = rules.map

        if let app = lastExternalApp, !app.isTerminated, let bid = app.bundleIdentifier {
            let appName = app.localizedName ?? bid
            let header = NSMenuItem(title: String(format: L("Default input source for %@"), appName), action: nil, keyEquivalent: "")
            header.isEnabled = false
            menu.addItem(header)
            let current = map[bid]
            for s in sources {
                let item = NSMenuItem(title: "   " + s.name, action: #selector(setRule(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = ["bid": bid, "name": appName, "src": s.id]
                item.state = (current == s.id) ? .on : .off
                menu.addItem(item)
            }
            let none = NSMenuItem(title: "   " + L("None"), action: #selector(setRule(_:)), keyEquivalent: "")
            none.target = self
            none.representedObject = ["bid": bid, "name": appName]
            none.state = current == nil ? .on : .off
            menu.addItem(none)
            menu.addItem(.separator())
        }

        let list = NSMenuItem(title: L("Saved Rules"), action: nil, keyEquivalent: "")
        let sub = NSMenu()
        let names = rules.appNames
        if map.isEmpty {
            let empty = NSMenuItem(title: L("(No rules yet)"), action: nil, keyEquivalent: ""); empty.isEnabled = false
            sub.addItem(empty)
        }
        let label = { (bid: String) in names[bid] ?? bid }
        for (bid, src) in map.sorted(by: { label($0.key).localizedStandardCompare(label($1.key)) == .orderedAscending }) {
            let item = NSMenuItem(title: String(format: L("%@ → %@   (click to remove)"), label(bid), nameOf(src)),
                                  action: #selector(setRule(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = ["bid": bid, "name": label(bid)]
            sub.addItem(item)
        }
        list.submenu = sub
        menu.addItem(list)

        let login = NSMenuItem(title: L("Launch at Login"), action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L("Quit InputKeeper"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc func setRule(_ sender: NSMenuItem) {
        guard let info = sender.representedObject as? [String: String], let bid = info["bid"] else { return }
        let src = info["src"]
        rules.set(bid, appName: info["name"] ?? bid, source: src)
        // 지금 맨 앞에 있는 앱에 규칙을 정했다면 바로 적용 (다음 전환까지 기다리지 않음)
        if let src, let front = NSWorkspace.shared.frontmostApplication, front.bundleIdentifier == bid {
            apply(src, for: front, delay: 0)
        }
    }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            let a = NSAlert(); a.messageText = L("Couldn’t change Launch at Login"); a.informativeText = error.localizedDescription; a.runModal()
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // Dock 아이콘 없이 메뉴 막대에만
app.run()
