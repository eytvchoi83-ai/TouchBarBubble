import AppKit

/// 아이폰 글라스 스타일 메모 입력창.
/// • 투명 블러 배경 (vibrancy)
/// • 둥근 카드 컴포넌트 (corner radius 16)
/// • 깔끔한 세로 스택 레이아웃
/// • 날짜/시간 옵션을 그룹화된 카드로 표현
final class MemoInputWindow: NSObject, NSWindowDelegate, NSTextFieldDelegate {

    // MARK: - Public

    var onConfirm: ((String, Date?) -> Void)?

    private var window: NSWindow?
    private var titleField: NSTextField!
    private var dateCheck: NSButton!
    private var timeCheck: NSButton!
    private var datePicker: NSDatePicker!
    private var timePicker: NSDatePicker!
    private var confirmButton: NSButton!
    private var cancelButton: NSButton!

    private let cardWidth: CGFloat = 360
    private let cardHeight: CGFloat = 400

    // MARK: - Show / Hide

    func show() {
        guard window == nil else {
            window?.makeKeyAndOrderFront(nil)
            return
        }

        let frame = NSRect(x: 0, y: 0, width: cardWidth, height: cardHeight)
        let style: NSWindow.StyleMask = [.titled, .fullSizeContentView, .closable]
        let win = NSWindow(contentRect: frame, styleMask: style,
                           backing: .buffered, defer: false)
        win.title = ""
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.hasShadow = true
        win.isOpaque = false
        // 글라스 효과: 반투명 검은 배경 + 블러
        win.backgroundColor = NSColor.clear
        win.appearance = NSAppearance(named: .vibrantDark)
        win.isMovableByWindowBackground = true
        win.center()
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.level = .floating
        win.isMovableByWindowBackground = true

        let vibrancyView = NSVisualEffectView()
        vibrancyView.blendingMode = .behindWindow
        vibrancyView.material = .hudWindow
        vibrancyView.state = .active
        vibrancyView.translatesAutoresizingMaskIntoConstraints = false

        win.contentView = vibrancyView
        buildLayout(in: vibrancyView)

        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        window = win

        DispatchQueue.main.async { [weak self] in
            self?.titleField.window?.makeFirstResponder(self?.titleField)
        }
    }

    func hide() {
        window?.orderOut(nil)
        reset()
    }

    // MARK: - Layout (Auto Layout 스택 기반)

    private func buildLayout(in container: NSView) {
        // --- 1. 헤더 라벨
        let header = makeLabel(L10n.t("add_prompt"), font: .systemFont(ofSize: 17, weight: .semibold),
                               color: .labelColor)

        // --- 2. 텍스트 입력 카드 (둥근 텍스트필드)
        titleField = NSTextField(string: "")
        titleField.placeholderString = L10n.t("add_placeholder")
        titleField.font = .systemFont(ofSize: 15, weight: .regular)
        titleField.delegate = self
        titleField.focusRingType = .none
        titleField.bezelStyle = .roundedBezel
        titleField.translatesAutoresizingMaskIntoConstraints = false
        titleField.wantsLayer = true
        titleField.layer?.cornerRadius = 10
        titleField.layer?.borderWidth = 1
        titleField.layer?.borderColor = NSColor.separatorColor.cgColor
        titleField.layer?.backgroundColor = NSColor.textBackgroundColor.cgColor

        // --- 3. 힌트
        let hint = makeLabel(L10n.t("add_optional"), font: .systemFont(ofSize: 11, weight: .regular),
                             color: .secondaryLabelColor)

        // --- 4. 옵션 카드 (날짜/시간) — 그룹화된 둥근 컨테이너
        let optionCard = NSView()
        optionCard.translatesAutoresizingMaskIntoConstraints = false
        optionCard.wantsLayer = true
        optionCard.layer?.cornerRadius = 10
        optionCard.layer?.borderWidth = 1
        optionCard.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.5).cgColor
        optionCard.layer?.backgroundColor = NSColor.textBackgroundColor.withAlphaComponent(0.5).cgColor

        dateCheck = NSButton(checkboxWithTitle: L10n.t("add_date"), target: self,
                             action: #selector(dateToggleChanged))
        dateCheck.controlSize = .regular
        dateCheck.translatesAutoresizingMaskIntoConstraints = false

        datePicker = makeDatePicker(.yearMonthDay)
        datePicker.dateValue = Date()
        // 체크 전 비활성 — 체크하면 활성화되어 타이핑/스피너 가능
        datePicker.isEnabled = false
        datePicker.translatesAutoresizingMaskIntoConstraints = false

        timeCheck = NSButton(checkboxWithTitle: L10n.t("add_time"), target: self,
                             action: #selector(timeToggleChanged))
        timeCheck.controlSize = .regular
        timeCheck.translatesAutoresizingMaskIntoConstraints = false

        timePicker = makeDatePicker(.hourMinute)
        timePicker.dateValue = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        timePicker.isEnabled = false
        timePicker.translatesAutoresizingMaskIntoConstraints = false

        // 옵션 카드 내부: 날짜 행, 시간 행 + separator
        optionCard.addSubview(dateCheck)
        optionCard.addSubview(datePicker)
        optionCard.addSubview(timeCheck)
        optionCard.addSubview(timePicker)

        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false
        optionCard.addSubview(separator)

        // 날짜 행: [✓ 날짜]                 [datePicker]
        NSLayoutConstraint.activate([
            dateCheck.leadingAnchor.constraint(equalTo: optionCard.leadingAnchor, constant: 14),
            dateCheck.topAnchor.constraint(equalTo: optionCard.topAnchor, constant: 10),
            datePicker.trailingAnchor.constraint(equalTo: optionCard.trailingAnchor, constant: -14),
            datePicker.centerYAnchor.constraint(equalTo: dateCheck.centerYAnchor),
            datePicker.widthAnchor.constraint(greaterThanOrEqualToConstant: 130),

            separator.leadingAnchor.constraint(equalTo: optionCard.leadingAnchor, constant: 14),
            separator.trailingAnchor.constraint(equalTo: optionCard.trailingAnchor, constant: -14),
            separator.topAnchor.constraint(equalTo: dateCheck.bottomAnchor, constant: 8),

            timeCheck.leadingAnchor.constraint(equalTo: optionCard.leadingAnchor, constant: 14),
            timeCheck.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 8),
            timeCheck.bottomAnchor.constraint(equalTo: optionCard.bottomAnchor, constant: -10),
            timePicker.trailingAnchor.constraint(equalTo: optionCard.trailingAnchor, constant: -14),
            timePicker.centerYAnchor.constraint(equalTo: timeCheck.centerYAnchor),
            timePicker.widthAnchor.constraint(greaterThanOrEqualToConstant: 100),
        ])

        // --- 5. 버튼 행 — 우측 정렬 [취소] [추가]
        cancelButton = NSButton(title: L10n.t("add_cancel"), target: self,
                                 action: #selector(cancel))
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.bezelStyle = .recessed
        cancelButton.controlSize = .regular
        cancelButton.keyEquivalent = "\u{1b}"
        cancelButton.wantsLayer = true
        cancelButton.layer?.cornerRadius = 10

        confirmButton = NSButton(title: L10n.t("add_confirm"), target: self,
                                   action: #selector(confirm))
        confirmButton.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.bezelStyle = .recessed
        confirmButton.controlSize = .regular
        confirmButton.keyEquivalent = "\r"
        confirmButton.wantsLayer = true
        confirmButton.layer?.cornerRadius = 10
        // 파란색 액센트 버튼
        confirmButton.layer?.backgroundColor = NSColor.controlAccentColor.cgColor
        // 텍스트를 흰색으로
        let attrTitle = NSAttributedString(
            string: L10n.t("add_confirm"),
            attributes: [.foregroundColor: NSColor.white,
                         .font: NSFont.systemFont(ofSize: 13, weight: .semibold)])
        confirmButton.attributedTitle = attrTitle

        // --- 6. 전체 배치 (수직 스택)
        container.addSubview(header)
        container.addSubview(titleField)
        container.addSubview(hint)
        container.addSubview(optionCard)
        container.addSubview(cancelButton)
        container.addSubview(confirmButton)

        let margin: CGFloat = 24
        let spacing: CGFloat = 14

        NSLayoutConstraint.activate([
            // 헤더
            header.topAnchor.constraint(equalTo: container.topAnchor, constant: margin + 8),
            header.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: margin),
            header.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -margin),

            // 텍스트 필드
            titleField.topAnchor.constraint(equalTo: header.bottomAnchor, constant: spacing),
            titleField.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: margin),
            titleField.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -margin),
            titleField.heightAnchor.constraint(equalToConstant: 34),

            // 힌트
            hint.topAnchor.constraint(equalTo: titleField.bottomAnchor, constant: 6),
            hint.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: margin + 4),

            // 옵션 카드
            optionCard.topAnchor.constraint(equalTo: hint.bottomAnchor, constant: spacing),
            optionCard.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: margin),
            optionCard.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -margin),

            // 버튼 행
            cancelButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -margin),
            cancelButton.trailingAnchor.constraint(equalTo: confirmButton.leadingAnchor, constant: -10),
            confirmButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -margin),
            confirmButton.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -margin),
            confirmButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
        ])
    }

    // MARK: - Helpers

    private func makeLabel(_ str: String, font: NSFont, color: NSColor) -> NSTextField {
        let l = NSTextField(labelWithString: str)
        l.font = font
        l.textColor = color
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }

    private func makeDatePicker(_ elements: NSDatePicker.ElementFlags) -> NSDatePicker {
        let picker = NSDatePicker()
        // .textFieldAndStepper — 텍스트 입력란 + 증감 스피너
        // 클릭하면 직접 타이핑/스피너 조작 가능. 레이아웃 깔끔.
        picker.datePickerStyle = .textFieldAndStepper
        picker.datePickerElements = elements
        picker.font = .systemFont(ofSize: 13, weight: .regular)
        picker.controlSize = .small
        picker.drawsBackground = false
        picker.translatesAutoresizingMaskIntoConstraints = false
        return picker
    }

    // MARK: - Actions

    @objc private func dateToggleChanged() {
        datePicker.isEnabled = dateCheck.state == .on
        if dateCheck.state != .on {
            timeCheck.state = .off
            timePicker.isEnabled = false
        }
    }

    @objc private func timeToggleChanged() {
        if timeCheck.state == .on {
            dateCheck.state = .on
            datePicker.isEnabled = true
        }
        timePicker.isEnabled = timeCheck.state == .on
    }

    @objc private func confirm() {
        let title = titleField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { hide(); return }

        var due: Date?
        if dateCheck.state == .on {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = TimeZone.current
            let dateOnly = cal.startOfDay(for: datePicker.dateValue)
            if timeCheck.state == .on {
                let t = timePicker.dateValue
                let h = cal.component(.hour, from: t)
                let m = cal.component(.minute, from: t)
                due = cal.date(bySettingHour: h, minute: m, second: 0, of: dateOnly)
            } else {
                due = cal.date(bySettingHour: 23, minute: 59, second: 0, of: dateOnly)
            }
        }

        onConfirm?(title, due)
        hide()
    }

    @objc private func cancel() {
        hide()
    }

    private func reset() {
        titleField?.stringValue = ""
        dateCheck?.state = .off
        timeCheck?.state = .off
    }

    // Enter → confirm, Escape → cancel
    func control(_ control: NSControl, textView: NSTextView,
                 doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            confirm()
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            cancel()
            return true
        }
        return false
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        reset()
    }
}
