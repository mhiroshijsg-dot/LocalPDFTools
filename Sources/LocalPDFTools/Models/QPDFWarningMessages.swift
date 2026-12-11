import Foundation

/// qpdf の警告の行を、画面に出すお知らせにする。
/// 保存したファイルが `qpdf --check` を通ったときだけ、よく知られた軽い傷はやさしい言葉に言い換え、
/// qpdf が添える「resulting file may have some problems」の行は省く（出力を確かめて問題が無かったので）。
/// 通らなかったとき・調べていないときは、これまでどおり qpdf の言葉のまま出す。
struct QPDFWarningMessages {
    /// qpdf の警告の行（標準エラーの 1 行ずつ）
    let warnings: [String]
    /// 保存したファイルが `qpdf --check` を通ったか（nil は調べていない）
    let outputPassedCheck: Bool?
    /// 保存したもの（ファイル名、分割なら「フォルダ名 の PDF」）
    let savedName: String

    /// 「qpdf: operation succeeded with warnings; resulting file may have some problems」のような締めの行
    private static let summaryPrefix = "qpdf: operation succeeded with warnings"
    /// スキャナーの PDF によくある、目録の「部品の数」（trailer の /Size）の書き違い
    private static let objectCountMarker = ": reported number of objects"

    var messages: [UserMessage] {
        let lines = Self.unique(warnings)
        guard outputPassedCheck == true else {
            var result = lines.map { UserMessage.warning(String(localized: "qpdf の警告: \($0)")) }
            if outputPassedCheck == false {
                result.append(.warning(String(localized: "保存した \(savedName) を qpdf で検査したところ、警告かエラーが出ました。開いて中身を確かめてください。")))
            }
            return result
        }

        var result: [UserMessage] = []
        var explainedFiles: [String] = []
        for line in lines where !line.hasPrefix(Self.summaryPrefix) {
            if let name = Self.fileWithWrongObjectCount(line) {
                guard !explainedFiles.contains(name) else { continue }
                explainedFiles.append(name)
                result.append(.note(String(localized: "元の PDF（\(name)）に、中の部品の数の書き違いという軽い傷がありました。スキャナーで作った PDF によくあるもので、qpdf が直して読みました。")))
            } else {
                result.append(.warning(String(localized: "qpdf の警告: \(line)")))
            }
        }
        result.append(.success(String(localized: "保存した \(savedName) を qpdf で検査し、問題は見つかりませんでした。")))
        return result
    }

    /// 「WARNING: <パス>: reported number of objects …」なら、そのファイルの名前
    private static func fileWithWrongObjectCount(_ line: String) -> String? {
        let prefix = "WARNING: "
        guard line.hasPrefix(prefix), let marker = line.range(of: objectCountMarker) else { return nil }
        let path = line[line.index(line.startIndex, offsetBy: prefix.count)..<marker.lowerBound]
        return (String(path) as NSString).lastPathComponent
    }

    /// 同じ行を 2 度出さない（順は保つ）
    private static func unique(_ lines: [String]) -> [String] {
        var seen: Set<String> = []
        return lines.filter { seen.insert($0).inserted }
    }
}
