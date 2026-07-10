import AppKit

/// 터치바 한 프레임을 2x 비트맵으로 굽는 렌더러.
/// 둥둥 떠다니는 **구름** 모양 버블을 단계별 색상/펄스와 그린다.
/// 구름 = 여러 개의 원을 겹쳐 뭉툭한 실루엣 생성 + 그림자 효과.
final class BubbleRenderer {
    static let size = NSSize(width: 420, height: 30)

    private var phase: CGFloat = 0          // 떠다니는 사인파 각도
    private var pulsePhase: CGFloat = 0     // 글로우 펄스
    private var driftPhase: CGFloat = 0     // 좌우 미세 흔들림

    /// t: 애니메이션 주기(초). activeMemo: nil이면 "비어 있음" 화면.
    func render(memo: Memo?, now: Date = Date(), t: TimeInterval) -> NSImage? {
        let size = Self.size
        let pw = Int(size.width) * 2
        let ph = Int(size.height) * 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pw, pixelsHigh: ph,
            bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)
        else { return nil }
        rep.size = size

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        defer { NSGraphicsContext.restoreGraphicsState() }

        // 1. 배경: OLED 검정
        NSColor.black.setFill()
        NSRect(origin: .zero, size: size).fill()

        // 2. 메모가 없으면 안내 텍스트 + 작은 구름 일러스트
        guard let memo = memo else {
            drawEmptyState(in: size, t: t)
            return image(from: rep, size: size)
        }

        // 3. 단계 산정
        let (secondsRemaining, isOverdue) = remainingInfo(memo: memo, now: now)
        let phaseType = BubblePhase.from(secondsRemaining: secondsRemaining, isOverdue: isOverdue)
        let palette = phaseType.palette

        // 4. 애니메이션 주기 갱신 — 구름이 자연스럽게 떠다니도록
        let buoy = phaseType.buoyancy
        let pspeed = phaseType.pulseSpeed
        phase = CGFloat((t * buoy * 1.5).truncatingRemainder(dividingBy: 2 * .pi))
        pulsePhase = CGFloat((t * pspeed * 1.8).truncatingRemainder(dividingBy: 2 * .pi))
        driftPhase = CGFloat((t * buoy * 0.7).truncatingRemainder(dividingBy: 2 * .pi))

        // 5. 둥둥 offset — 사인파 (수직 떠다님 + 좌우 미세 흔들림)
        let bobY = sin(phase) * 3.0 * buoy
        let driftX = sin(driftPhase) * 1.5 * buoy

        // 6. 구름 그리기
        drawCloud(in: size, memo: memo, palette: palette,
                  bobY: bobY, driftX: driftX, pulse: pulsePhase,
                  phaseType: phaseType, secondsRemaining: secondsRemaining,
                  isOverdue: isOverdue, t: t)

        return image(from: rep, size: size)
    }

    // MARK: - helpers

    /// 남은 초(기한 지남 = 음수 그대로)와 overdue 여부.
    /// 음수를 0으로 자르면 "+몇 분 지남" 표시가 불가능해지므로 원값을 넘긴다.
    private func remainingInfo(memo: Memo, now: Date) -> (TimeInterval?, Bool) {
        guard let due = memo.dueDate else { return (nil, false) }
        let s = due.timeIntervalSince(now)
        return (s, s < 0)
    }

    private func image(from rep: NSBitmapImageRep, size: NSSize) -> NSImage {
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    private func drawEmptyState(in size: NSSize, t: TimeInterval) {
        // 작은 구름 일러스트가 살짝 떠다니며 안내
        let bobY = sin(CGFloat(t * 1.2)) * 1.5
        drawSmallCloud(in: size, centerY: size.height / 2 + bobY,
                        color: NSColor(white: 0.35, alpha: 1),
                        glow: NSColor(white: 0.4, alpha: 0.3),
                        cloudW: 40, cloudH: 14)

        let text = L10n.t("ov_empty")
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: NSColor(white: 0.55, alpha: 1),
        ]
        let ts = text.size(withAttributes: attrs)
        text.draw(at: NSPoint(x: (size.width - ts.width) / 2,
                              y: (size.height - ts.height) / 2 - bobY),
                  withAttributes: attrs)
    }

    /// 구름 모양 버블: 둥근 알약 + bumps 그리기.
    /// 폐인: 버그 추적 쉽게 단순 둥근 알약형으로 폴백.
    private func drawCloud(in size: NSSize, memo: Memo,
                            palette: (bubble: NSColor, glow: NSColor, text: NSColor),
                            bobY: CGFloat, driftX: CGFloat, pulse: CGFloat,
                            phaseType: BubblePhase,
                            secondsRemaining: TimeInterval?, isOverdue: Bool,
                            t: TimeInterval) {
        // 텍스트 폭 → 버블 폭 산정
        let title = memo.title
        let timeText = timeLabel(secondsRemaining: secondsRemaining, isOverdue: isOverdue,
                                  hasDue: memo.dueDate != nil)
        let titleFont = NSFont.systemFont(ofSize: 12, weight: .semibold)
        let timeFont = NSFont.monospacedSystemFont(ofSize: 10, weight: .medium)
        let titleAttrs: [NSAttributedString.Key: Any] = [.font: titleFont, .foregroundColor: palette.text]
        let timeAttrs: [NSAttributedString.Key: Any] = [.font: timeFont, .foregroundColor: palette.text]
        let titleW = title.size(withAttributes: titleAttrs).width
        let timeW = timeText.isEmpty ? 0 : (timeText.size(withAttributes: timeAttrs).width + 10)
        let contentPadding: CGFloat = 16
        let cloudMinW: CGFloat = 100

        let contentW = titleW + timeW + contentPadding * 2
        let rawW = max(contentW + 20, cloudMinW)
        let cloudW = min(rawW, size.width - 8)
        let cloudH: CGFloat = 22

        // 중앙 정렬 + 떠다님 offset
        let bubbleX = (size.width - cloudW) / 2 + driftX
        let bubbleY = (size.height - cloudH) / 2 + bobY
        let bubbleRect = NSRect(x: bubbleX, y: bubbleY, width: cloudW, height: cloudH)

        // 1. 글로우 (펄스) — 연한 원형 후광
        let pulseAlpha = 0.25 + 0.30 * (sin(pulse) + 1) / 2.0
        for i in 0..<3 {
            let glowExpand = CGFloat(i + 1) * 2.0
            let glowAlpha = pulseAlpha * (0.6 - CGFloat(i) * 0.18)
            let glowColor = NSColor(calibratedRed: palette.glow.redComponent,
                                     green: palette.glow.greenComponent,
                                     blue: palette.glow.blueComponent,
                                     alpha: glowAlpha)
            glowColor.setFill()
            let glowRect = NSRect(x: bubbleRect.minX - glowExpand,
                                   y: bubbleRect.minY - glowExpand,
                                   width: bubbleRect.width + glowExpand * 2,
                                   height: bubbleRect.height + glowExpand * 2)
            NSBezierPath(roundedRect: glowRect,
                         xRadius: glowRect.height / 2,
                         yRadius: glowRect.height / 2).fill()
        }

        // 2. 구름 본체 — 둥근 알약형 (항상 그려짐)
        let bodyAlpha: CGFloat = phaseType == .overdue ? 0.6 : 0.92
        let bodyColor = NSColor(calibratedRed: palette.bubble.redComponent,
                                 green: palette.bubble.greenComponent,
                                 blue: palette.bubble.blueComponent,
                                 alpha: bodyAlpha)
        bodyColor.setFill()
        NSBezierPath(roundedRect: bubbleRect,
                     xRadius: cloudH / 2,
                     yRadius: cloudH / 2).fill()

        // 3. 구름 bumps — 상단에 작은 원들로 뭉툭함 추가
        let bumpCount = max(3, min(5, Int(cloudW / 40)))
        let bumpStep = cloudW / CGFloat(bumpCount + 1)
        let bumpR: CGFloat = cloudH * 0.35
        for i in 1...bumpCount {
            let bx = bubbleRect.minX + CGFloat(i) * bumpStep
            // wobble — 시간차로 살짝 커졌다 작아짐
            let wob = (phaseType == .urgent ? 1.2 :
                       phaseType == .soon ? 0.6 : 0.3)
            let actualR = bumpR + CGFloat(wob) * sin(CGFloat(t * 1.8) + CGFloat(i))
            bodyColor.setFill()
            NSBezierPath(ovalIn: NSRect(x: bx - actualR,
                                          y: bubbleRect.maxY - actualR * 1.2,
                                          width: actualR * 2,
                                          height: actualR * 2)).fill()
        }

        // 4. 그림자 — 구름 아래쪽 살짝 어둡게
        NSColor(calibratedRed: 0, green: 0, blue: 0, alpha: 0.15).setFill()
        let shadowRect = NSRect(x: bubbleX + 3, y: bubbleY - 2,
                                 width: cloudW - 6, height: 3)
        NSBezierPath(roundedRect: shadowRect, xRadius: 1.5, yRadius: 1.5).fill()

        // 5. overdue만 빨강 테두리
        if phaseType == .overdue {
            palette.glow.setStroke()
            let strokePath = NSBezierPath(roundedRect: bubbleRect,
                                            xRadius: cloudH / 2,
                                            yRadius: cloudH / 2)
            strokePath.lineWidth = 1.5
            strokePath.stroke()
        }

        // 6. 텍스트: 제목 + 잔여 시간
        let titleX = bubbleX + contentPadding
        let titleDrawText: String
        let maxTitleW = cloudW - timeW - contentPadding * 2
        if titleW > maxTitleW {
            titleDrawText = truncateTitle(title, toWidth: maxTitleW, font: titleFont)
        } else {
            titleDrawText = title
        }
        let titleDrawH = titleDrawText.size(withAttributes: titleAttrs).height
        let titleY = bubbleY + (cloudH - titleDrawH) / 2 + bobY * 0.5
        titleDrawText.draw(at: NSPoint(x: titleX, y: titleY), withAttributes: titleAttrs)

        if !timeText.isEmpty {
            let timeTextX = bubbleX + cloudW - timeW - contentPadding + 4
            let timeTextH = timeText.size(withAttributes: timeAttrs).height
            let timeTextY = bubbleY + (cloudH - timeTextH) / 2 + bobY * 0.5
            // 시간 텍스트 뒤 반투명 알약 배경
            let timePillW = timeText.size(withAttributes: timeAttrs).width + 8
            let timePillH: CGFloat = 14
            let timePillRect = NSRect(x: timeTextX - 4, y: timeTextY - 1,
                                       width: timePillW, height: timePillH)
            NSColor(calibratedRed: 0, green: 0, blue: 0, alpha: 0.25).setFill()
            NSBezierPath(roundedRect: timePillRect, xRadius: timePillH / 2,
                         yRadius: timePillH / 2).fill()
            timeText.draw(at: NSPoint(x: timeTextX, y: timeTextY), withAttributes: timeAttrs)
        }
    }

    /// 작은 장식용 구름 (empty 상태)
    private func drawSmallCloud(in size: NSSize, centerY: CGFloat,
                                 color: NSColor, glow: NSColor,
                                 cloudW: CGFloat, cloudH: CGFloat) {
        let cx = (size.width - cloudW) / 2
        let cy = centerY - cloudH / 2
        // 둥근 그림자
        NSColor(calibratedRed: glow.redComponent, green: glow.greenComponent,
                blue: glow.blueComponent, alpha: 0.4).setFill()
        let ex: CGFloat = 1.5
        NSBezierPath(ovalIn: NSRect(x: cx - ex, y: cy - ex,
                                      width: cloudW + ex * 2,
                                      height: cloudH + ex * 2)).fill()
        // 구름 bumps
        color.setFill()
        let bumpCount = 3
        let bumpStep = cloudW / CGFloat(bumpCount - 1)
        let baseY = cy + cloudH * 0.2
        for i in 0..<bumpCount {
            let bx = cx + CGFloat(i) * bumpStep
            let edgeFactor = 1.0 - CGFloat(abs(Double(i) - Double(bumpCount - 1) / 2.0)) / Double(bumpCount) * 0.2
            let r = cloudH * 0.55 * CGFloat(edgeFactor)
            NSBezierPath(ovalIn: NSRect(x: bx - r, y: baseY - r,
                                          width: r * 2, height: r * 2)).fill()
        }
        // 베이스
        NSBezierPath(roundedRect: NSRect(x: cx, y: cy,
                                           width: cloudW, height: cloudH * 0.5),
                     xRadius: cloudH * 0.25, yRadius: cloudH * 0.25).fill()
    }

    /// 잔여 시간 표시레이블. 10분 미만이면 분:초, 아니면 h:m 등.
    private func timeLabel(secondsRemaining: TimeInterval?, isOverdue: Bool, hasDue: Bool) -> String {
        guard hasDue, let s = secondsRemaining else { return "" }
        if isOverdue {
            let overdueSec = -s
            if overdueSec < 3600 {
                let m = Int(overdueSec) / 60
                return "+\(m)m"
            } else {
                let h = Int(overdueSec) / 3600
                return "+\(h)h"
            }
        }
        if s < 600 {
            let m = Int(s) / 60
            let sec = Int(s) % 60
            return String(format: "%d:%02d", m, sec)
        }
        if s < 3600 {
            let m = Int(s) / 60
            return "\(m)m"
        }
        if s < 86400 {
            let h = Int(s) / 3600
            let m = (Int(s) % 3600) / 60
            return m == 0 ? "\(h)h" : "\(h)h\(m)m"
        }
        let d = Int(s) / 86400
        return "\(d)d"
    }

    /// 폭 제한에 맞춰 끝에 … 붙이기
    private func truncateTitle(_ s: String, toWidth w: CGFloat, font: NSFont) -> String {
        let ellipsis = "…"
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        if s.size(withAttributes: attrs).width <= w { return s }
        let ellipsisW = ellipsis.size(withAttributes: attrs).width
        let limit = w - ellipsisW
        var result = ""
        for ch in s {
            let candidate = result + String(ch)
            if candidate.size(withAttributes: attrs).width > limit { break }
            result = candidate
        }
        return result + ellipsis
    }
}
