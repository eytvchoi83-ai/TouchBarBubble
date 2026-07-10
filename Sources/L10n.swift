import Foundation

/// 시스템 언어 설정에 따라 UI 문자열을 고른다.
/// 지원: 한국어, 영어, 일본어, 중국어(간체/번체), 러시아어 — 그 외에는 영어.
/// 사용자가 메뉴에서 수동 언어 선택 시 `overrideLanguage`가 우선.
enum L10n {
    /// 사용자 수동 선택 (nil = 시스템 언어 자동)
    static var overrideLanguage: String? {
        get { UserDefaults.standard.string(forKey: "language") }
        set {
            if let v = newValue { UserDefaults.standard.set(v, forKey: "language") }
            else { UserDefaults.standard.removeObject(forKey: "language") }
            _current = nil  // 캐시 무효화
        }
    }

    /// 지원 언어 목록 (메뉴 표시용)
    static let supported: [(code: String, name: String, flag: String)] = [
        ("auto", "Auto", "🌐"),
        ("ko", "한국어", "🇰🇷"),
        ("en", "English", "🇺🇸"),
        ("ja", "日本語", "🇯🇵"),
        ("zh-Hans", "简体中文", "🇨🇳"),
        ("zh-Hant", "繁體中文", "🇹🇼"),
        ("ru", "Русский", "🇷🇺"),
    ]

    private static var _current: String?
    static var language: String {
        if let cached = _current { return cached }
        let resolved: String
        if let override = overrideLanguage, override != "auto" {
            resolved = override
        } else {
            resolved = detectSystemLanguage()
        }
        _current = resolved
        return resolved
    }

    private static func detectSystemLanguage() -> String {
        for lang in Locale.preferredLanguages {
            if lang.hasPrefix("ko") { return "ko" }
            if lang.hasPrefix("ja") { return "ja" }
            if lang.hasPrefix("zh-Hant") || lang.hasPrefix("zh-TW") || lang.hasPrefix("zh-HK") { return "zh-Hant" }
            if lang.hasPrefix("zh") { return "zh-Hans" }
            if lang.hasPrefix("ru") { return "ru" }
            if lang.hasPrefix("en") { return "en" }
        }
        return "en"
    }

    static func t(_ key: String) -> String {
        tables[language]?[key] ?? tables["en"]?[key] ?? key
    }

    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), arguments: args)
    }

    private static let tables: [String: [String: String]] = [
        "ko": [
            "menu_add": "새 메모 추가…",
            "menu_paste": "클립보드에서 메모 추가",
            "menu_clear_done": "완료한 메모 정리",
            "menu_clear_all": "모든 메모 삭제",
            "menu_show": "터치바에 표시",
            "menu_hide": "터치바에서 숨기기",
            "menu_quit": "종료",
            "menu_log": "로그 열기",
            "menu_language": "언어",
            "menu_count": "활성 메모: %d",
            "menu_next": "다음: %@",
            "menu_empty": "메모가 없습니다",
            "add_title": "새 메모",
            "add_prompt": "메모할 일을 입력하세요",
            "add_placeholder": "예: 택배 받기",
            "add_date": "날짜",
            "add_time": "시간",
            "add_confirm": "추가",
            "add_cancel": "취소",
            "add_optional": "날짜/시간은 선택입니다",
            "ov_empty": "🫧 탭 = 새 메모",
            "ov_hint": "탭하여 새 메모",
        ],
        "en": [
            "menu_add": "New Memo…",
            "menu_paste": "Add from Clipboard",
            "menu_clear_done": "Clear Completed",
            "menu_clear_all": "Clear All Memos",
            "menu_show": "Show on Touch Bar",
            "menu_hide": "Hide from Touch Bar",
            "menu_quit": "Quit",
            "menu_log": "Open Log",
            "menu_language": "Language",
            "menu_count": "Active memos: %d",
            "menu_next": "Next: %@",
            "menu_empty": "No memos",
            "add_title": "New Memo",
            "add_prompt": "What do you want to remember?",
            "add_placeholder": "e.g. Pick up package",
            "add_date": "Date",
            "add_time": "Time",
            "add_confirm": "Add",
            "add_cancel": "Cancel",
            "add_optional": "Date/time is optional",
            "ov_empty": "🫧 Tap to add memo",
            "ov_hint": "Tap to add memo",
        ],
        "ja": [
            "menu_add": "新しいメモ…",
            "menu_paste": "クリップボードから追加",
            "menu_clear_done": "完了したメモを削除",
            "menu_clear_all": "すべてのメモを削除",
            "menu_show": "Touch Barに表示",
            "menu_hide": "Touch Barから隠す",
            "menu_quit": "終了",
            "menu_log": "ログを開く",
            "menu_language": "言語",
            "menu_count": "アクティブメモ: %d",
            "menu_next": "次: %@",
            "menu_empty": "メモがありません",
            "add_title": "新しいメモ",
            "add_prompt": "何をメモしますか？",
            "add_placeholder": "例：荷物を受け取る",
            "add_date": "日付",
            "add_time": "時間",
            "add_confirm": "追加",
            "add_cancel": "キャンセル",
            "add_optional": "日付/時間は任意です",
            "ov_empty": "🫧 タップ = 新規メモ",
            "ov_hint": "タップして新規メモ",
        ],
        "zh-Hans": [
            "menu_add": "新备忘…",
            "menu_paste": "从剪贴板添加",
            "menu_clear_done": "清理已完成",
            "menu_clear_all": "删除全部",
            "menu_show": "在触控栏显示",
            "menu_hide": "隐藏触控栏",
            "menu_quit": "退出",
            "menu_log": "打开日志",
            "menu_language": "语言",
            "menu_count": "活跃备忘: %d",
            "menu_next": "下一个: %@",
            "menu_empty": "没有备忘",
            "add_title": "新备忘",
            "add_prompt": "要记住什么？",
            "add_placeholder": "例：取快递",
            "add_date": "日期",
            "add_time": "时间",
            "add_confirm": "添加",
            "add_cancel": "取消",
            "add_optional": "日期/时间可选",
            "ov_empty": "🫧 点按添加",
            "ov_hint": "点按添加备忘",
        ],
        "zh-Hant": [
            "menu_add": "新備忘…",
            "menu_paste": "從剪貼簿新增",
            "menu_clear_done": "清理已完成",
            "menu_clear_all": "刪除全部",
            "menu_show": "在觸控列顯示",
            "menu_hide": "隱藏觸控列",
            "menu_quit": "結束",
            "menu_log": "開啟記錄",
            "menu_language": "語言",
            "menu_count": "活躍備忘: %d",
            "menu_next": "下一個: %@",
            "menu_empty": "沒有備忘",
            "add_title": "新備忘",
            "add_prompt": "要記住什麼？",
            "add_placeholder": "例：取快遞",
            "add_date": "日期",
            "add_time": "時間",
            "add_confirm": "新增",
            "add_cancel": "取消",
            "add_optional": "日期/時間可選",
            "ov_empty": "🫧 點按新增",
            "ov_hint": "點按新增備忘",
        ],
        "ru": [
            "menu_add": "Новая заметка…",
            "menu_paste": "Добавить из буфера",
            "menu_clear_done": "Очистить выполненные",
            "menu_clear_all": "Удалить все",
            "menu_show": "Показать на Touch Bar",
            "menu_hide": "Скрыть с Touch Bar",
            "menu_quit": "Выход",
            "menu_log": "Открыть лог",
            "menu_language": "Язык",
            "menu_count": "Активных: %d",
            "menu_next": "Далее: %@",
            "menu_empty": "Нет заметок",
            "add_title": "Новая заметка",
            "add_prompt": "Что запомнить?",
            "add_placeholder": "напр. Забрать посылку",
            "add_date": "Дата",
            "add_time": "Время",
            "add_confirm": "Добавить",
            "add_cancel": "Отмена",
            "add_optional": "Дата/время необязательны",
            "ov_empty": "🫧 Тап = новая заметка",
            "ov_hint": "Тап для новой заметки",
        ],
    ]
}
