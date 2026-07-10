import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let touchBarController = TouchBarController()
    private let renderer = BubbleRenderer()
    private let inputWindow = MemoInputWindow()
    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private var userHidden = false
    private var frameIndex: TimeInterval = 0
    private var lastRenderedKey: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Log.info("TouchBarBubble started")

        setupStatusItem()
        touchBarController.install()
        touchBarController.onTap = { [weak self] in
            self?.inputWindow.show()
        }
        touchBarController.onCheck = { [weak self] in
            self?.completeCurrent()
        }
        touchBarController.onUserToggle = { [weak self] shown in
            self?.userHidden = !shown
        }
        inputWindow.onConfirm = { [weak self] title, due in
            self?.addMemo(title: title, dueDate: due)
        }

        // 30fps로 애니메이션 + 데이터 갱신
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t

        touchBarController.present()
    }

    func applicationWillTerminate(_ notification: Notification) {
        touchBarController.teardown()
        timer?.invalidate()
    }

    // MARK: - Tick

    private func tick() {
        frameIndex += 1.0 / 30.0
        touchBarController.ensureVisible(shouldShow: !userHidden)

        let next = MemoStore.shared.next
        if let image = renderer.render(memo: next, t: frameIndex) {
            touchBarController.update(image: image)
        }

        // 상태바 아이콘/메뉴는 상태가 바뀔 때만 갱신
        let key = statusKey
        if key != lastRenderedKey {
            lastRenderedKey = key
            updateStatusItem()
            Log.info("tick — next=\(next?.title ?? "nil") active=\(MemoStore.shared.memos.filter { !$0.isCompleted }.count)")
        }
    }

    private var statusKey: String {
        let count = MemoStore.shared.memos.filter { !$0.isCompleted }.count
        let next = MemoStore.shared.next
        let nextTitle = next?.title ?? ""
        let nextDue = next?.dueDate?.timeIntervalSince1970 ?? 0
        return "\(count)|\(nextTitle)|\(nextDue)"
    }

    // MARK: - Actions

    private func addMemo(title: String, dueDate: Date?) {
        let memo = Memo(title: title, dueDate: dueDate)
        MemoStore.shared.add(memo)
        Log.info("memo added: \(title) due=\(dueDate?.description ?? "nil")")
        lastRenderedKey = nil
    }

    private func completeCurrent() {
        guard let next = MemoStore.shared.next else { return }
        MemoStore.shared.complete(id: next.id)
        Log.info("memo completed: \(next.title)")
        lastRenderedKey = nil
    }

    // MARK: - Status item & menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "bubble.left.and.bubble.right",
                                    accessibilityDescription: "터치바 메모")
            if button.image == nil { button.title = "🫧" }
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    private func updateStatusItem() {
        let active = MemoStore.shared.active
        if let button = statusItem.button {
            if active.isEmpty {
                button.image = NSImage(systemSymbolName: "bubble.left.and.bubble.right",
                                        accessibilityDescription: "터치바 메모")
                button.title = ""
            } else {
                button.image = nil
                button.title = "🫧 \(active.count)"
            }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let active = MemoStore.shared.active
        if active.isEmpty {
            let item = NSMenuItem(title: L10n.t("menu_empty"), action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        } else {
            let countItem = NSMenuItem(
                title: L10n.f("menu_count", active.count), action: nil, keyEquivalent: "")
            countItem.isEnabled = false
            menu.addItem(countItem)
            menu.addItem(.separator())

            for memo in active.prefix(5) {
                let title = menuTitle(for: memo)
                let item = NSMenuItem(title: title, action: #selector(completeMemo(_:)),
                                      keyEquivalent: "")
                item.target = self
                item.representedObject = memo.id
                item.state = .off
                menu.addItem(item)
            }
            menu.addItem(.separator())
        }

        let add = NSMenuItem(title: L10n.t("menu_add"), action: #selector(addMemoMenu),
                              keyEquivalent: "n")
        add.target = self
        menu.addItem(add)

        let paste = NSMenuItem(title: L10n.t("menu_paste"), action: #selector(addFromClipboard),
                               keyEquivalent: "v")
        paste.target = self
        paste.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(paste)

        menu.addItem(.separator())

        if MemoStore.shared.memos.contains(where: { $0.isCompleted }) {
            let clearDone = NSMenuItem(title: L10n.t("menu_clear_done"),
                                       action: #selector(clearDone), keyEquivalent: "")
            clearDone.target = self
            menu.addItem(clearDone)
        }
        let clearAll = NSMenuItem(title: L10n.t("menu_clear_all"),
                                   action: #selector(clearAll), keyEquivalent: "")
        clearAll.target = self
        menu.addItem(clearAll)
        menu.addItem(.separator())

        let showItem = NSMenuItem(
            title: L10n.t(touchBarController.isPresented ? "menu_hide" : "menu_show"),
            action: #selector(toggleTouchBar), keyEquivalent: "b")
        showItem.target = self
        menu.addItem(showItem)

        let log = NSMenuItem(title: L10n.t("menu_log"), action: #selector(openLog), keyEquivalent: "")
        log.target = self
        menu.addItem(log)

        // Language submenu
        let langItem = NSMenuItem(title: L10n.t("menu_language"), action: nil, keyEquivalent: "")
        let langMenu = NSMenu()
        let current = L10n.overrideLanguage ?? "auto"
        for (code, name, flag) in L10n.supported {
            let item = NSMenuItem(title: "\(flag) \(name)", action: #selector(languageChanged(_:)),
                                  keyEquivalent: "")
            item.target = self
            item.representedObject = code
            item.state = (code == current) ? .on : .off
            langMenu.addItem(item)
        }
        langItem.submenu = langMenu
        menu.addItem(langItem)

        menu.addItem(NSMenuItem(
            title: L10n.t("menu_quit"), action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"))
    }

    @objc private func languageChanged(_ sender: NSMenuItem) {
        guard let code = sender.representedObject as? String else { return }
        L10n.overrideLanguage = (code == "auto") ? nil : code
        Log.info("language changed to: \(code)")
        // 메뉴 재구성을 위해 상태 키 무효화
        lastRenderedKey = nil
    }

    private func menuTitle(for memo: Memo) -> String {
        guard let due = memo.dueDate else { return memo.title }
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        let now = Date()
        let cal = Calendar.current
        if cal.isDateInToday(due) {
            formatter.dateFormat = "HH:mm"
            return "\(memo.title) — \(formatter.string(from: due))"
        } else if cal.isDateInTomorrow(due) {
            formatter.dateFormat = "HH:mm"
            return "\(memo.title) — 내일 \(formatter.string(from: due))"
        } else if due < now {
            formatter.dateFormat = "M/d HH:mm"
            return "⚠️ \(memo.title) — \(formatter.string(from: due))"
        } else {
            formatter.dateFormat = "M/d HH:mm"
            return "\(memo.title) — \(formatter.string(from: due))"
        }
    }

    @objc private func addMemoMenu() {
        inputWindow.show()
    }

    @objc private func addFromClipboard() {
        let pb = NSPasteboard.general
        guard let s = pb.string(forType: .string)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !s.isEmpty else { return }
        let memo = Memo(title: s.replacingOccurrences(of: "\n+", with: " ",
                                                     options: .regularExpression))
        MemoStore.shared.add(memo)
        Log.info("memo added from clipboard: \(memo.title)")
        lastRenderedKey = nil
    }

    @objc private func completeMemo(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID else { return }
        MemoStore.shared.complete(id: id)
        lastRenderedKey = nil
    }

    @objc private func clearDone() {
        MemoStore.shared.clearCompleted()
        lastRenderedKey = nil
    }

    @objc private func clearAll() {
        MemoStore.shared.clearAll()
        lastRenderedKey = nil
    }

    @objc private func toggleTouchBar() {
        if touchBarController.isPresented {
            touchBarController.minimize()
            userHidden = true
        } else {
            touchBarController.present()
            userHidden = false
        }
    }

    @objc private func openLog() {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/TouchBarBubble.log")
        NSWorkspace.shared.open(url)
    }
}
