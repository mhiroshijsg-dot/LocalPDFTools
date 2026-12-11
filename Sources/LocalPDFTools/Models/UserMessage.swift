import Foundation

/// 画面に出すお知らせ。種類で色を分ける（2026-12-11 村田さんの指示）:
/// 失敗は赤（error）・処理はしたが確かめてほしいことは黄（warning）・うまくいったと確かめたことは緑（success）・
/// したことのただの知らせは灰色（note）
struct UserMessage: Identifiable, Equatable {
    enum Kind { case error, warning, success, note }

    let id = UUID()
    let kind: Kind
    let text: String

    static func error(_ text: String) -> UserMessage { UserMessage(kind: .error, text: text) }
    static func warning(_ text: String) -> UserMessage { UserMessage(kind: .warning, text: text) }
    static func success(_ text: String) -> UserMessage { UserMessage(kind: .success, text: text) }
    static func note(_ text: String) -> UserMessage { UserMessage(kind: .note, text: text) }
}
