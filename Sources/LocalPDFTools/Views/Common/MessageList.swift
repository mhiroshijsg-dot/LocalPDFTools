import SwiftUI

/// お知らせの一覧。失敗は赤・確かめてほしいことは黄・うまくいったことは緑・ただの知らせは灰色（UserMessage.Kind）。
/// 文字は選択でき、右のボタンでコピーできる
struct MessageList: View {
    let messages: [UserMessage]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(messages) { message in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: symbol(message.kind))
                        .foregroundStyle(color(message.kind))
                    Text(message.text)
                        .foregroundStyle(textColor(message.kind))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        DesktopActions.copy(message.text)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.borderless)
                    .help("コピー")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(color(message.kind).opacity(backgroundOpacity(message.kind)))
                )
            }
        }
    }

    private func symbol(_ kind: UserMessage.Kind) -> String {
        switch kind {
        case .error: return "xmark.octagon.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .success: return "checkmark.circle.fill"
        case .note: return "info.circle.fill"
        }
    }

    private func color(_ kind: UserMessage.Kind) -> Color {
        switch kind {
        case .error: return .red
        case .warning: return .yellow
        case .success: return .green
        case .note: return .secondary
        }
    }

    /// 黄や緑の文字は白い地で読みにくいので、文字を色にするのは失敗（赤）だけ。黄・緑は印と地の色で示す
    private func textColor(_ kind: UserMessage.Kind) -> Color {
        switch kind {
        case .error: return .red
        case .warning, .success: return .primary
        case .note: return .secondary
        }
    }

    private func backgroundOpacity(_ kind: UserMessage.Kind) -> Double {
        switch kind {
        case .error: return 0.09
        case .warning: return 0.16
        case .success: return 0.10
        case .note: return 0.06
        }
    }
}
