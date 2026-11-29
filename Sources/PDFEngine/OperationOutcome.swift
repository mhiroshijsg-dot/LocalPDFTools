import Foundation

/// 保存が終わったときの結果（「元 4.9 MB → 新 1.1 MB」の表示に使う）
public struct OperationOutcome: Sendable {
    public let destination: URL
    /// 入力の合計の大きさ（結合なら全ファイルの合計）
    public let inputBytes: Int64
    public let outputBytes: Int64
    /// qpdf が出した警告（成功はしている）
    public let warnings: [String]
    /// 圧縮したときだけ: 作り直した画像の数など
    public let compression: CompressionResult?
    /// 警告があったときだけ: 保存したファイルが `qpdf --check` で警告もエラーも無かったか（nil は調べていない）
    public let outputPassedCheck: Bool?

    public init(destination: URL, inputBytes: Int64, outputBytes: Int64, warnings: [String],
                compression: CompressionResult? = nil, outputPassedCheck: Bool? = nil) {
        self.destination = destination
        self.inputBytes = inputBytes
        self.outputBytes = outputBytes
        self.warnings = warnings
        self.compression = compression
        self.outputPassedCheck = outputPassedCheck
    }

    /// 圧縮の結果と出力の検査の結果を付けた写し
    func with(compression: CompressionResult?, outputPassedCheck: Bool?) -> OperationOutcome {
        OperationOutcome(destination: destination, inputBytes: inputBytes, outputBytes: outputBytes,
                         warnings: warnings, compression: compression, outputPassedCheck: outputPassedCheck)
    }
}
