<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" alt="InputKeeper icon"></p>

# InputKeeper

A tiny macOS menu bar app that remembers which keyboard input source each app should use, and switches to it automatically whenever you return to that app.

Write code in your editor in English, chat in Korean (or Japanese, Chinese…) in your messenger, and never press the input-switch key by mistake again.

## Features
- **Per-app input source:** pick a default input source for the frontmost app from the menu bar.
- **Reliable switching:** retries once if macOS drops a CJK input switch, and ignores stale switches when you flick between apps quickly.
- **Lightweight:** no Dock icon, no network, no tracking. Rules stay on your Mac.
- **Launch at Login** toggle.
- Menu localized in English, Korean, Japanese, Simplified and Traditional Chinese. Input source names follow your system language.

## Usage
1. Click the ⌨️ icon in the menu bar.
2. Under **Default input source for _App_**, choose the input source for the app you were just using.
3. Manage or remove rules under **Saved Rules**.

## Requirements
macOS 13 Ventura or later.

## Build
- **Xcode:** open `InputKeeper.xcodeproj` and run (App Sandbox enabled, as on the App Store).
- **Quick local build without Xcode project:** `./build.sh` builds an ad-hoc signed `InputKeeper.app`.

## Privacy
InputKeeper collects no data. See [PRIVACY.md](PRIVACY.md).

## License
[MIT](LICENSE)

---

## 한국어

InputKeeper는 앱마다 쓸 입력기(한글/영어 등)를 기억해 두었다가, 그 앱으로 돌아올 때 자동으로 바꿔 주는 macOS 메뉴 막대 앱입니다.

- 메뉴 막대 ⌨️ 아이콘 → **"(앱 이름)의 기본 입력기"**에서 방금 쓰던 앱의 입력기를 고르면 끝입니다.
- 한글 입력기 전환이 가끔 씹히는 문제를 한 번 더 확인해 다시 전환합니다.
- 데이터 수집·네트워크 연결이 없고, 규칙은 Mac 안에만 저장됩니다.
- macOS 13 이상.
