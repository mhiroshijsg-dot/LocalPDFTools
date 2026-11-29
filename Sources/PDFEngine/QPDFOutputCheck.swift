import Foundation

/// 保存した PDF を `qpdf --check` で検査する（中身は変えない）。
/// qpdf が入力の傷に警告を出しながら保存したとき、その傷が出力に残っていないかを確かめるのに使う。
/// MEMO(2026-11-30・by claude): qpdf は警告付きで成功すると「resulting file may have some problems」と添えるが、
/// 実際には読むときに直していて、書いた出力はきれいなことが多い（スキャナーの PDF の部品の数の書き違いなど）。
/// 確かめずに「問題ない」とは言わない。
public struct QPDFOutputCheck {
    let runner: QPDFRunner

    public init(runner: QPDFRunner) {
        self.runner = runner
    }

    /// 警告もエラーも無ければ true（終了コード 0）
    public func isClean(_ url: URL) async throws -> Bool {
        try await runner.run(["--check", url.path]).exitCode == 0
    }

    /// すべて警告もエラーも無ければ true
    public func areClean(_ urls: [URL]) async throws -> Bool {
        for url in urls where !(try await isClean(url)) {
            return false
        }
        return true
    }
}
