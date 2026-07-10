import AppKit

/// 터치바 탭을 손가락이 닿는 순간(touch down)에 전달하는 버튼.
final class TouchDownButton: NSButton {
    var onTouchDown: (() -> Void)?

    override func touchesBegan(with event: NSEvent) {
        onTouchDown?()
        super.touchesBegan(with: event)
    }
}

/// 컨트롤 스트립의 버블 버튼과, 그걸 눌렀을 때 뜨는
/// 시스템 모달 터치바(메모 화면)를 관리한다. TouchBarDino와 같은 구조.
final class TouchBarController: NSObject, NSTouchBarDelegate {
    static let trayItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarbubble.tray")
    static let bubbleItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarbubble.bubble")
    static let closeItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarbubble.close")
    static let checkItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarbubble.check")

    /// 버블이 탭됐을 때 (입력창 열기)
    var onTap: (() -> Void)?
    /// 체크 버튼 탭 — 현재 메모 완료
    var onCheck: (() -> Void)?
    var onUserToggle: ((Bool) -> Void)?
    private(set) var isPresented = false

    private lazy var bubbleButton: TouchDownButton = {
        let button = TouchDownButton(title: "", target: self, action: #selector(bubbleActionFired))
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleNone
        button.allowedTouchTypes = [.direct]
        button.onTouchDown = { [weak self] in self?.onTap?() }
        return button
    }()

    private var trayItem: NSCustomTouchBarItem?
    private var constraintsInstalled = false
    private lazy var bar: NSTouchBar = {
        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [
            Self.closeItemIdentifier,
            Self.bubbleItemIdentifier,
            Self.checkItemIdentifier,
        ]
        return bar
    }()

    func update(image: NSImage) {
        bubbleButton.image = image
    }

    func install() {
        let item = NSCustomTouchBarItem(identifier: Self.trayItemIdentifier)
        let image = NSImage(systemSymbolName: "bubble.left.and.bubble.right",
                            accessibilityDescription: "메모")?
            .withSymbolConfiguration(.init(pointSize: 16, weight: .regular, scale: .medium))
            ?? NSImage(named: NSImage.touchBarTextListTemplateName)!
        let button = NSButton(image: image, target: self, action: #selector(trayTapped))
        button.bezelStyle = NSButton.BezelStyle.rounded
        item.view = button
        trayItem = item
        if TouchBarPrivateAPI.addSystemTrayItem(item) {
            TouchBarPrivateAPI.setControlStripPresence(
                identifier: Self.trayItemIdentifier.rawValue, visible: true)
            Log.info("control strip item installed")
        }
    }

    func present() {
        if TouchBarPrivateAPI.presentSystemModal(
            bar, systemTrayItemIdentifier: Self.trayItemIdentifier) {
            if !isPresented { Log.info("bubble bar presented") }
            isPresented = true
        }
    }

    private var lastEnsure = Date.distantPast

    func ensureVisible(shouldShow: Bool) {
        let visible = bar.isVisible
        guard shouldShow || isPresented else { return }
        guard !visible, Date().timeIntervalSince(lastEnsure) > 3 else { return }
        lastEnsure = Date()
        Log.info("touch bar not visible; re-presenting")
        present()
    }

    func minimize() {
        guard isPresented else { return }
        TouchBarPrivateAPI.minimizeSystemModal(bar)
        isPresented = false
        Log.info("bubble bar minimized")
    }

    func teardown() {
        TouchBarPrivateAPI.dismissSystemModal(bar)
        if let trayItem {
            TouchBarPrivateAPI.setControlStripPresence(
                identifier: Self.trayItemIdentifier.rawValue, visible: false)
            TouchBarPrivateAPI.removeSystemTrayItem(trayItem)
        }
        isPresented = false
    }

    @objc private func trayTapped() {
        if isPresented {
            minimize()
            onUserToggle?(false)
        } else {
            present()
            onUserToggle?(true)
        }
    }

    @objc private func closeTapped() {
        minimize()
        onUserToggle?(false)
    }

    @objc private func checkTapped() {
        onCheck?()
    }

    @objc private func bubbleActionFired() {
        // touchesBegan이 잡히면 onTouchDown이 처리; 여기는 폴백.
        onTap?()
    }

    // MARK: NSTouchBarDelegate

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        switch identifier {
        case Self.bubbleItemIdentifier:
            let item = NSCustomTouchBarItem(identifier: identifier)
            item.visibilityPriority = .high
            item.view = bubbleButton
            if !constraintsInstalled {
                constraintsInstalled = true
                bubbleButton.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    bubbleButton.widthAnchor.constraint(equalToConstant: BubbleRenderer.size.width),
                    bubbleButton.heightAnchor.constraint(equalToConstant: BubbleRenderer.size.height),
                ])
            }
            return item
        case Self.closeItemIdentifier:
            let item = NSCustomTouchBarItem(identifier: identifier)
            let image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: "닫기")
                ?? NSImage(named: NSImage.touchBarGoDownTemplateName)!
            item.view = NSButton(image: image, target: self, action: #selector(closeTapped))
            return item
        case Self.checkItemIdentifier:
            let item = NSCustomTouchBarItem(identifier: identifier)
            let image = NSImage(systemSymbolName: "checkmark.circle", accessibilityDescription: "완료")
                ?? NSImage(named: NSImage.touchBarQuickLookTemplateName)!
            item.view = NSButton(image: image, target: self, action: #selector(checkTapped))
            return item
        default:
            return nil
        }
    }
}
