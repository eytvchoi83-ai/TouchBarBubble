import Foundation
import AppKit

/// 메모 하나. 제목 + (선택) 만료일. duedate가 nil이면 '기한 없음' 버블.
struct Memo: Codable, Equatable, Identifiable {
    var id: UUID
    var title: String
    var dueDate: Date?       // nil = 기한 없음 (늘 둥둥)
    var createdAt: Date
    var completedAt: Date?  // 완료 처리 시각

    init(id: UUID = UUID(), title: String, dueDate: Date? = nil,
         createdAt: Date = Date(), completedAt: Date? = nil) {
        self.id = id
        // 앞뒤 공백 정리, 빈 줄 바꿈 단일화
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\n+", with: "\n", options: .regularExpression)
        self.dueDate = dueDate
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    var isCompleted: Bool { completedAt != nil }
}

/// 잔여 시간에 따른 애니메이션/색상 단계.
///  - relaxed: 1시간+ 남음 (여유)
///  - soon:    1시간 이내 (곧)
///  - urgent:  10분 이내 (임박)
///  - overdue: 期限 지남
///  - none:    기한 없음
enum BubblePhase: Int, CaseIterable {
    case relaxed, soon, urgent, overdue, none

    /// 기한까지 남은 시간(초)으로 단계 산정. dueDate == nil → .none.
    static func from(secondsRemaining: TimeInterval?, isOverdue: Bool) -> BubblePhase {
        guard let s = secondsRemaining else { return .none }
        if isOverdue { return .overdue }
        if s <= 600 { return .urgent }      // 10분
        if s <= 3600 { return .soon }       // 1시간
        return .relaxed
    }

    /// 단계별 색상 팔레트 (RGB). 따뜻한 파스텔 → 강렬한 경고 톤.
    var palette: (bubble: NSColor, glow: NSColor, text: NSColor) {
        switch self {
        case .relaxed: // 시원한 파스텔 — 민트/하늘
            return (NSColor(red: 0.42, green: 0.78, blue: 0.92, alpha: 1),
                    NSColor(red: 0.55, green: 0.85, blue: 0.95, alpha: 0.7),
                    NSColor(white: 1, alpha: 1))
        case .soon:    // 따뜻한 노랑
            return (NSColor(red: 0.95, green: 0.84, blue: 0.45, alpha: 1),
                    NSColor(red: 1.0,  green: 0.90, blue: 0.55, alpha: 0.7),
                    NSColor(white: 0.15, alpha: 1))
        case .urgent:  // 주황→빨강 강렬
            return (NSColor(red: 0.96, green: 0.55, blue: 0.40, alpha: 1),
                    NSColor(red: 1.0,  green: 0.65, blue: 0.45, alpha: 0.85),
                    NSColor(white: 1, alpha: 1))
        case .overdue: // 차분한 회색 + 빨강 테두리
            return (NSColor(red: 0.55, green: 0.5, blue: 0.5, alpha: 1),
                    NSColor(red: 0.85, green: 0.35, blue: 0.35, alpha: 0.7),
                    NSColor(white: 0.95, alpha: 1))
        case .none:    // 기한 없음 — 라벤더
            return (NSColor(red: 0.70, green: 0.65, blue: 0.92, alpha: 1),
                    NSColor(red: 0.80, green: 0.75, blue: 1.00, alpha: 0.6),
                    NSColor(white: 1, alpha: 1))
        }
    }

    /// 둥둥 떠다니는 정도 (0=정지, 1=활발).
    var buoyancy: Double {
        switch self {
        case .relaxed: return 0.7
        case .soon:    return 1.0
        case .urgent:  return 1.5
        case .overdue: return 0.3
        case .none:    return 0.5
        }
    }

    /// 글로우 펄스 강도 (urgent에서 활발).
    var pulseSpeed: Double {
        switch self {
        case .relaxed: return 0.6
        case .soon:    return 1.2
        case .urgent:  return 2.5
        case .overdue: return 0.4
        case .none:    return 0.5
        }
    }
}

/// 메모 데이터 저장소. JSON으로 `~/Library/Application Support`에 영속화.
final class MemoStore {
    static let shared = MemoStore()

    private let url: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/TouchBarBubble")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("memos.json")
    }()

    private(set) var memos: [Memo] = []
    private let queue = DispatchQueue(label: "memo-store")

    private init() { load() }

    func load() {
        queue.sync {
            guard let data = try? Data(contentsOf: url),
                  let list = try? JSONDecoder().decode([Memo].self, from: data) else { return }
            memos = list
        }
    }

    func save() {
        queue.async { [self] in
            let snapshot = memos
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    // MARK: - CRUD

    func add(_ memo: Memo) {
        queue.sync { memos.append(memo) }
        save()
    }

    func remove(id: UUID) {
        queue.sync { memos.removeAll { $0.id == id } }
        save()
    }

    func complete(id: UUID) {
        queue.sync {
            if let i = memos.firstIndex(where: { $0.id == id }) {
                memos[i].completedAt = Date()
            }
        }
        save()
    }

    func clearCompleted() {
        queue.sync { memos.removeAll { $0.isCompleted } }
        save()
    }

    func clearAll() {
        queue.sync { memos.removeAll() }
        save()
    }

    // MARK: - Helpers

    /// 활성(미완료) 메모. dueDate 오름차순 — 기한 없는 건 뒤로.
    var active: [Memo] {
        queue.sync {
            memos.filter { !$0.isCompleted }
                .sorted { a, b in
                    switch (a.dueDate, b.dueDate) {
                    case let (ad?, bd?): return ad < bd
                    case (nil, _?): return false
                    case (_?, nil): return true
                    default: return a.createdAt < b.createdAt
                    }
                }
        }
    }

    /// 가장 임박한 활성 메모.
    var next: Memo? { active.first }
}
