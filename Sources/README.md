# Sources の中身

どのファイルが何をしているかの一覧。ファイルを足したり役割を変えたりしたら、ここも直す。

## 開き方

`LocalPDFTools.xcodeproj` を Xcode で開く。⌘R でアプリが起動し、⌘U で検査（テスト）が走る。
フォルダの中のファイルは Xcode に自動で入る（ファイルを足しても、プロジェクトの設定を直す必要はない）。

## 3 つのフォルダ（Xcode では 3 つの「ターゲット」）

| フォルダ | 何か | アプリに入るか |
|---|---|---|
| `Sources/LocalPDFTools/` | アプリ本体（画面とボタンの動き） | 入る |
| `Sources/PDFEngine/` | PDF の処理（qpdf の呼び出し・保存）。画面を持たない部品（フレームワーク） | 入る（本体から使う） |
| `Tests/PDFEngineTests/` | `PDFEngine` の検査。合成した PDF で結合・回転・暗号化の解除などを確かめる | 入らない |

## ビルドと .app

| ファイル | 役割 |
|---|---|
| `LocalPDFTools.xcodeproj` | Xcode のプロジェクト。バージョン番号（MARKETING_VERSION）もここ |
| `scripts/bundle_qpdf.sh` | Xcode のビルドの最後に毎回走り、Homebrew の qpdf とそのライブラリを .app に入れて署名する。⌘R でも配る形と同じ中身になる |
| `scripts/make_app.sh` | 配る形（Release）の .app を `build/LocalPDFTools.app` に作り、Releases に載せる zip（`build/LocalPDFTools-<バージョン>.zip`）も作る。クラッシュレポートを読むための dSYM は `build/dSYMs/LocalPDFTools-<バージョン>-<ID の頭 8 文字>/` に残す（配らない） |
| `scripts/make_icon.swift` | アプリのアイコンを図形で描いて `Sources/LocalPDFTools/Assets.xcassets/AppIcon.appiconset/` に書き出す（`swift scripts/make_icon.swift`）。色や形はこのファイルの数値で決まる |

覚え方: **見た目は `Views`、ボタンを押したあとの動きは `Models`、PDF そのものの処理は `PDFEngine`**。
こう分けておくと、見た目を変えても PDF の処理を壊さない。

## 動く順番

```
LocalPDFToolsApp.swift          起動の入口。作業台の窓 1 つと、ヘルプの窓（⌘?）と、設定の窓（⌘,）を作る
   ↓
Views/WorkspaceView.swift       作業台（窓全体）。左に PDF の並び、右にやること（操作のカード）、下に保存
   ↓ 「実行して保存…」が押されたら
Models/WorkspaceRunner.swift    保護を外す確認 → 保存ダイアログ（分割は場所を選ぶダイアログ 1 回）→ 処理 → 結果
   ↓
PDFEngine/PDFPipeline.swift     解除 → 回転 → 結合 → 圧縮 を指定の順に続けて行う（パスワードは要る時点で聞く）
PDFEngine/PDFPipeline+Split.swift  分割のとき: 解除 → 回転 → 分割 → 圧縮 を続けて行い、新しいフォルダにまとめて置く
   ↓
PDFEngine/PDFDecryptor・PDFRotator・PDFMerger・PDFCompressor   それぞれ qpdf を呼ぶ
   ↓
PDFEngine/OutputWriter.swift    一時フォルダで作ってから保存先へ移す（入力と同じ場所には保存させない）
```

文字の抽出は、この流れとは別（PDF を変えない）:

```
Views/OperationListView.swift   「文字の抽出」のスイッチをオン → 文字の層を読む（Models/TextExtractionModel.swift）
   ↓ 「文字を見る…」
Views/TextExtractionSheet.swift ページごとの文字。層の無いページは「OCR する」を押したときだけ読む
   ↓
PDFEngine/PDFTextExtractor.swift  文字の層は PDFKit で、OCR はページを画像にして（PageImageRenderer）Vision で（TextRecognizer）
   ↓ 「.txt で保存…」
Models/TextExportRunner.swift   まとめて 1 つか、ファイルごとに保存ダイアログ
```

ヘルプ（説明の文章は `Models/Help/Topics/` にだけ書く）:

```
メニュー「ヘルプ」→「LocalPDFTools のヘルプ」（Views/Help/HelpCommands.swift）
   ↓ ヘルプの窓を開く（開いていた項目は設定 HelpTopic.selectionKey に覚えてある）
Views/Help/HelpWindowView.swift  左に項目の一覧（Models/Help/HelpTopicGroup.swift）、右に説明（HelpTopicView）
   ↓ 左上の欄に語を入れると、左は検索の一覧（HelpSearchResults。探すのは Models/Help/HelpSearch.swift）
```

## LocalPDFTools/（アプリ本体）

### 入口と全体

| ファイル | 役割 |
|---|---|
| `LocalPDFToolsApp.swift` | 起動の入口。作業台の窓を 1 つ・ヘルプの窓・設定の窓を作り、メニュー「ヘルプ」の中身を置き換える。作業台の状態（`Workspace`）を 1 組だけ持つ |
| `AppDelegate.swift` | SwiftUI だけでは決められない振る舞い。窓を閉じたらアプリも終わる |
| `AppInfo.swift` | アプリ名 |
| `Assets.xcassets` | アプリのアイコン（AppIcon）。中の PNG は `scripts/make_icon.swift` が作るので、手で描き換えない |
| `Localizable.xcstrings` | 画面の文の英訳（String Catalog）。鍵は日本語の文そのもの。数で形が変わる英語は複数形の形で持つ |
| `InfoPlist.xcstrings` | Info.plist の文（著作権の欄）の日本語と英語 |

### Views/（画面の見た目）

| ファイル | 役割 |
|---|---|
| `WorkspaceView.swift` | 窓全体（作業台）。左にファイルの並び、右にやること、下に結果と保存の欄。上のツールバーに「PDF を追加」（⌘O）と「すべて外す」。回転のシートを開く |
| `FileListView.swift` | 入れた PDF の並び（ドラッグで並べ替え）と合計。空のときは大きな「ここにドロップ」 |
| `FileRowView.swift` | 並びの 1 行（番号・1 ページ目の絵・名前・ページ数と大きさ・「制限あり」「要パスワード」「しおりあり」「○ ページ回転」の色付きの札・外すボタン） |
| `OperationListView.swift` | やること＝操作のカードの並び（暗号化の解除・回転・結合・圧縮は設定の順。文字の抽出は PDF の保存の流れとは別なので、いつも最後） |
| `CompressionDetailsView.swift` | 圧縮のカードの中身。品質（高・中・低）と「詳細」（開くと構造の圧縮・解像度・JPEG の画質・図の線を減らす・図を画像にする・大きさの内訳）、その下に目安・目標の大きさ・試算 |
| `FigureRasterizationSection.swift` | 圧縮のカードの中の「図を画像にする」（スイッチ・重い図の数・目安・解像度・「図を選ぶ…」）。既定はオフ |
| `FigureListSheet.swift` | 図を選ぶシート（全ファイルの重い図をファイルごとに並べ、画像にする図にチェックを付ける） |
| `FigureRowView.swift` | 図を選ぶシートの 1 行（チェック・縮小表示・ページ・描く命令の数・今の大きさ → 目安・効果なし） |
| `SaveBar.swift` | これから行うこと（`PlanSummaryView`）・保存名（結合のとき・1 ファイルのとき）・保存先と「変更…」・「実行して保存…」とできない理由 |
| `PlanSummaryView.swift` | 「解除 → 回転 → 結合 → 1 つの PDF にして保存」のように、オンにした操作を実行する順に矢印でつないで見せる |
| `SplitDetailsView.swift` | 分割のカードの中身（分け方・「ページを見て分ける…」・いくつに分かれるか・しおりの注意） |
| `SplitOptionsForm.swift` | 分け方の選ぶ欄（1 ページずつ・N ページごと・範囲を書く・切れ目を選ぶ）と、分け方ごとの指定。カードとシートで使う |
| `SplitPagesSheet.swift` | 分割のシート（印刷の画面の形）。左にページの縮小表示、右に分け方とできるファイル |
| `FileSplitSection.swift` | 分割のシートのファイル 1 つ分（縮小表示と、ページの間の切れ目） |
| `SplitPageCell.swift` | 分割のシートの縮小表示 1 枚分（ページ番号・何番目のファイルに入るか） |
| `CutGapButton.swift` | ページの間の切れ目（はさみと点線）。押すと切れ目を付け外しする |
| `SplitPreviewList.swift` | 分割のシートの「できるファイル」（名前とページ数） |
| `RotatePagesSheet.swift` | 回転のシート。全ファイルのページを並べ、「すべて右に 90°」など |
| `FilePagesSection.swift` | 回転のシートのファイル 1 つ分（ページの縮小表示。クリックで回す） |
| `PageThumbnailView.swift` | 縮小表示 1 枚分（画像・ページ番号・「右に 90°」の札・回すページは青い枠） |
| `TextExtractionDetailsView.swift` | 文字の抽出のカードの中身（「文字を見る…」・文字の層あり / なしのページ数） |
| `TextExtractionSheet.swift` | 文字の抽出のシート。全ファイルのページごとの文字・読み間違いの注意・OCR の進み具合と中止・.txt の保存（まとめて 1 つ / ファイルごと）。閉じたら OCR は止める |
| `FileTextSection.swift` | 文字の抽出のシートのファイル 1 つ分（「層なしのページを OCR」・すべてコピー・パスワードが要るときの「パスワードを入れて読む…」） |
| `PageTextView.swift` | 文字の抽出のシートの 1 ページ分（文字の層 / OCR / 層なしの札・文字・「OCR する」「読み直す」・コピー） |
| `LanguageSettingsSection.swift` | 設定の窓の「言語」の欄（変えたら、開き直すと切り替わると知らせる） |
| `SettingsView.swift` | 設定の窓（⌘,）。言語と、操作を行う順番（解除はいつも最初・残りはドラッグか右クリックで並べ替え・順番の見本・おすすめの順に戻す） |

`WorkspaceView.swift`・`RotatePagesSheet.swift`・`TextExtractionSheet.swift`・`Help/HelpWindowView.swift` の末尾の `#Preview` は、Xcode のプレビュー（右側にその場で描かれる画面）の設定。

### Views/Previews/（プレビュー用。配る .app には入らない）

| ファイル | 役割 |
|---|---|
| `PreviewSamples.swift` | プレビューに使う見本のデータ（架空のファイル名を並べた作業台・番号入りの見本 PDF を回した作業台・文字を読んだ後の作業台） |

### Views/Common/（いくつかの画面で使う部品）

| ファイル | 役割 |
|---|---|
| `DropZone.swift` | PDF がまだ無いときの大きな案内（「ここにドロップ」・「ファイルを選ぶ…」・この Mac の中だけで処理する旨） |
| `OutputNameField.swift` | 保存名の入力欄・文字数・文字数の上限（上限を超えると赤字） |
| `OutcomeView.swift` | 保存後の緑のカード（保存した名前と場所・「元 → 新」の大きさ・ファイル名の文字数・Finder で表示） |
| `SplitOutcomeView.swift` | 分割して保存した後の緑のカード（作ったフォルダ・ファイルの数・合計と一番大きいファイル・一覧・Finder で表示） |
| `MessageList.swift` | エラー・警告（赤字）とお知らせの一覧。記号付きの帯で出す。右にコピーボタン |
| `Badge.swift` | ファイル名の横の小さな札（記号と色付き） |
| `SymbolTile.swift` | 色の付いた角丸の四角に白い記号。操作の印とヘルプの項目の印の共通の形 |
| `OperationIcon.swift` | 操作の印（`SymbolTile`）。解除は橙・回転は青・結合は紫など、操作ごとの色もここで決める |
| `OperationChip.swift` | 流れの矢印の中の、操作 1 つ分の小さな札（印＋短い名前）と矢印。「これから行うこと」とヘルプの順番の図で使う |
| `OperationCard.swift` | 操作 1 つ分のカード（印・名前・一言・スイッチ。オンのときだけ詳しい内容。結合と分割のように同時に使えないときは理由を出してスイッチを止める） |
| `FirstPageThumbnail.swift` | ファイルの行に出す 1 ページ目の小さな絵（パスワードが要る PDF は鍵の印） |

### Views/Help/（ヘルプの窓）

| ファイル | 役割 |
|---|---|
| `HelpCommands.swift` | メニュー「ヘルプ」→「LocalPDFTools のヘルプ」（⌘?）。標準の「ヘルプは利用できません」を置き換える |
| `HelpWindowView.swift` | ヘルプの窓。左に項目の一覧（見出しごと）、右に説明。開いている項目は設定に覚える。左上の欄でヘルプの中を探せる |
| `HelpSearchResults.swift` | 検索しているときの左側。見つかった所を項目ごとに並べる（見出しと前後の文）。押すと右にその説明 |
| `HelpHighlight.swift` | 探した語に黄色い印を付ける（一覧と説明の両方） |
| `HelpTopicView.swift` | 項目 1 つ分の説明（印と見出し・「見た目: 変わらない」などの札・図・段落のカード）。検索の一覧から来たら、見つかった段落まで動かす |
| `HelpSectionCard.swift` | 段落のまとまり 1 つ分のカード（見出し・文・箇条書き。**太字**・`命令`・リンクが効く） |
| `HelpFlowFigure.swift` | 使い方の流れの図（PDF を入れる → 操作をオンにする → 実行して保存） |
| `HelpOrderFigure.swift` | 操作の順番の図（今の設定の順） |
| `HelpLicensesButton.swift` | 同梱した部品のライセンスの文を Finder で表示するボタン |

### Models/Help/（ヘルプの中身）

説明の文章はここにだけ書く。新しい操作を作ったら、`Topics/` に項目を足し、`HelpTopicGroup.swift` の並びにも入れる。
文は 1 つのリテラルで書く（`+` でつなぐと英訳の鍵が作れない）。英訳は `Localizable.xcstrings` に足す。

| ファイル | 役割 |
|---|---|
| `HelpTopic.swift` | 項目 1 つ分（見出し・一言・影響の札・図・段落）。窓の id・開いている項目を覚える設定の名前 |
| `HelpTopicGroup.swift` | サイドバーの見出し（使い方・操作・そのほか）と並び |
| `HelpSearch.swift` | ヘルプの中を探す（表示中の言語の文で。空白で区切った語がすべて入っている所。大文字と小文字・全角と半角は区別しない） |
| `HelpSearchHit.swift` | 検索で見つかった所 1 つ（項目と段落のまとまり・一覧に出す前後の文） |
| `HelpSection.swift` | 段落のまとまり 1 つ分（見出し・文・箇条書き） |
| `HelpEffect.swift` | 「画質: 変わらない」などの札 1 枚（気を付けてほしい変化は橙） |
| `HelpIcon.swift` | 項目の印（操作の項目は操作と同じ色、それ以外は灰色） |
| `HelpAttachment.swift` | 文章の他に出すもの（流れの図・順番の図・ライセンスのボタン） |
| `Topics/HelpTopic+*.swift` | 項目ごとの文章（はじめに・使い方の流れ・操作の順番・操作 6 つ・よくある質問・使っている部品） |

### Models/（画面の状態と、ボタンを押したときの動き）

| ファイル | 役割 |
|---|---|
| `Workspace.swift` | 作業台の状態（ファイルの並び・チェックした操作・保存名・保存先・結果）と、実行できない理由・保護が外れるファイル |
| `WorkspaceRunner.swift` | 「実行して保存…」の流れ。結合ありなら保存ダイアログ 1 回、結合なしならファイルごとに保存ダイアログ（キャンセルしたものは飛ばして最後に知らせる）。分割ありなら場所を 1 回選び、ファイルごとに新しいフォルダを作る |
| `SplitModel.swift` | 分割のやり方の選択（分け方・N・書いた範囲・切れ目）。ページの間を押したときの切れ目の付け外し |
| `SplitMode.swift` | 分割の分け方 4 つの名前と、PDF が 1 つのときだけ使えるか |
| `WorkFile.swift` | 入れた PDF 1 つ分（情報・暗号化の状態・ページの回し方・縮小表示・圧縮の分析の結果・ページごとの文字）。パスワードは持たない |
| `TextExtractionModel.swift` | 文字の抽出の状態。文字の層を読む（スイッチをオンにしたとき）・OCR（押したときだけ。中止できる）・.txt の保存の結果 |
| `TextExportRunner.swift` | 文字を .txt に保存する流れ（まとめて 1 つ / ファイルごとに保存ダイアログ。キャンセルしたものは飛ばして知らせる） |
| `CompressionModel.swift` | 圧縮のやり方の選択・分析（圧縮をオンにしたときに初めて行う。重い図を探すのもここ）・目安・試算（押したときだけ。中止できる）・図の選択と縮小表示（シートを開いたときだけ描く） |
| `CompressionPreset.swift` | 圧縮の品質（高 300 dpi・中 150 dpi と JPEG 中・低 100 dpi と JPEG 低）。選ぶと詳細の設定をまとめて書き換える。今の設定がどの品質かも判定する |
| `Operation.swift` | 操作の名前と一言とアイコン（文字の抽出は PDF の保存の流れに入らないので `step` が nil） |
| `OperationOrder.swift` | 操作の順番の設定（解除はいつも最初・おすすめは 回転 → 結合 → 分割 → 圧縮。新しく足した操作は 1 つ前の操作の後ろに入れる） |
| `AppLanguage.swift` | 画面の言語（Mac に合わせる・日本語・English）。このアプリの AppleLanguages を書き換える。切り替わるのは次の起動から |
| `SuggestedName.swift` | 保存名の初期値（`一番上の名前_merge.pdf`・`元の名前_unlocked_rotated_compressed.pdf`・分割のフォルダは `元の名前_split`・文字は `元の名前.txt`・まとめたら `一番上の名前_merge.txt`） |
| `ThumbnailCache.swift` | 縮小表示を作って覚えておく（同じページを何度も描かない） |
| `OutputName.swift` | 保存名に `.pdf` を付ける・文字数を数える・上限を超えたかを判定する |
| `UserMessage.swift` | 画面に出すお知らせ 1 件（エラー・警告・お知らせの区別と文） |
| `QPDFWarningMessages.swift` | qpdf の警告の行をお知らせにする。保存したファイルが `qpdf --check` を通ったときだけ、よく知られた軽い傷（部品の数の書き違い）をやさしい言葉に言い換え、「resulting file may have some problems」の行を省く |

### Services/（Mac の機能を呼ぶ部品）

| ファイル | 役割 |
|---|---|
| `FilePanels.swift` | 「開く」「フォルダを選ぶ」「保存」（PDF・.txt）のダイアログと、分割で新しいフォルダを作る場所を選ぶダイアログ |
| `PasswordPrompt.swift` | パスワードが要る時点で 1 回聞く小窓。読んだらすぐ入力欄を空にし、どこにも保存しない |
| `UnlockConfirmation.swift` | 「PDF の保護を外します。よろしいですか？」の確認 |
| `DesktopActions.swift` | Finder でファイルを表示する・文字をコピーする |

## PDFEngine/（PDF の処理。画面を持たない）

| ファイル | 役割 |
|---|---|
| `Localizable.xcstrings` | エンジンの文（エラーなど）の英訳 |
| `EngineBundle.swift` | エンジンの文の訳を引く場所（`String(localized: "…", bundle: .engine)`） |
| `ListText.swift` | 語を並べる区切り（日本語「、」「・」・英語「, 」）と箇条書きの頭 |
| `QPDFRunner.swift` | qpdf のコマンドを呼ぶ。.app の中（Xcode の ⌘R も含む）では同梱の qpdf、テストでは Homebrew の qpdf を使う。qpdf が落ちたときは終了コードとして返さずエラーにする |
| `QPDFOutputCheck.swift` | 保存した PDF を `qpdf --check` で検査する（qpdf が警告を出したときだけ使う） |
| `QPDFPassword.swift` | qpdf にパスワードを渡す方法。引数ではなく標準入力で渡す（引数は他のプログラムから見えるため） |
| `PDFPipeline.swift` | 解除 → 回転 → 結合 → 圧縮 を指定の順に続けて行い、最後の 1 つだけ保存先へ置く。パスワードは要る時点で聞き（違えば聞き直す）、そのまま qpdf に渡す。結合の後に回すときは通しのページ番号に直す |
| `PipelineStep.swift` | 続けて行える操作（解除・回転・結合・分割・圧縮） |
| `PDFPipeline+Split.swift` | 分割の流れ。解除 → 回転 → 分割 → 圧縮 を指定の順に行い、新しいフォルダにまとめて置く。分割の後に回すときは元のページ番号で当てる |
| `SplitPlan.swift` | 分割のやり方（1 ページずつ・N ページごと・範囲・切れ目）を、ファイルごとのページの範囲にする |
| `PageRangeParser.swift` | 「1-3, 5, 8-」のように書いた範囲を読む（全角・「、」・前後の空白も読む） |
| `PDFSplitter.swift` | 分割。範囲ごとに `qpdf --empty --pages 入力 1-3 --`、同じページ数ずつなら `qpdf --split-pages=N` 1 回。暗号化としおりは引き継がれない |
| `SplitPiece.swift` | 分けたファイル 1 つ分（場所・元のページ番号・大きさ）と名前の付け方（`元の名前_p1-3.pdf`） |
| `SplitOutcome.swift` | 分割して保存した結果（作ったフォルダ・分けたファイル・合計と一番大きいファイルの大きさ） |
| `FolderOutputWriter.swift` | 新しいフォルダに保存する。一時フォルダで中身を作ってからフォルダごと移す。同じ名前があれば「名前 2」にして、既にあるフォルダには触らない |
| `PDFCompressor.swift` | 圧縮。順番は 重複を探す → 図を画像にする → 線を減らす → 画像の縮小・再圧縮・灰色 → Type1 フォントを CFF に → 重複の付け替えと要らないデータを捨てる。すべて `qpdf --update-from-json` で差し戻す。構造の圧縮は `--object-streams=generate --recompress-flate --compression-level=9`。中止できる。要らないデータ・重複・色の無い画像・フォントの作り直しの 4 つは、選ぶ欄なしでいつも行う |
| `ImageRecompressor.swift` | 画像 1 つの作り直し（Mac 標準の画像処理）。JPEG は縮小・画質、可逆の画像は縮小だけ。色の無い RGB の画像は灰色にする（JPEG は灰色にするだけなら 1 割以上小さくなるときだけ）。小さくならなければ作り直さない |
| `ColorlessPixels.swift` | RGB の画像が色の無い画像かの判定（可逆はぴったり同じとき・JPEG は少しのぶれを許すが印鑑などの色があれば不可） |
| `ExtraDataStripper.swift` | 要らないデータを辞書から外す（/PieceInfo・ページの /Thumb・文書全体以外の /Metadata） |
| `DuplicateObjectFinder.swift` | 中身がまったく同じ部品を探す。データを持つ部品は長さと辞書で候補 → 候補のデータだけ qpdf で取り出して SHA-256 で比べる。データを持たない小さな部品（フォントの辞書・字幅など）も比べる（ページ・注釈・しおり・フォームの欄・レイヤーは除く）。まとめると同じになる部品があるので、変わらなくなるまで繰り返す。重複 → 残す方の対応を返す |
| `PDFFontConverter.swift` | 圧縮の段: Type1 のフォント（/FontFile）を CFF（/FontFile3 /Type1C）に作り直して差し替える。作り直せない・小さくならないフォントは元のまま |
| `Type1ToCFFConverter.swift` | Type1 → CFF の作り直しの流れ（読む → 字形ごとに形にする → CFF の描き方にする → 組み立てる）。読めなければ nil |
| `Type1Font.swift` | 読み取った Type1 フォントの中身（名前・行列・枠・文字の割り当て・Private の値・Subrs・CharStrings） |
| `Type1FontParser.swift` | Type1 フォントを読む（平文の部分と、eexec の暗号を解いた部分。字形の描き方の暗号も解く） |
| `PostScriptTokens.swift` | Type1 の平文の部分を語に区切る |
| `Type1BinaryScanner.swift` | Type1 の暗号を解いた部分を語に区切る（RD の後のバイトは長さのとおりに読む） |
| `Type1CharStringInterpreter.swift` | Type1 の字形の描き方を実行して形にする（下請け・flex・手がかりの入れ替え・seac・div） |
| `GlyphOutline.swift` | 字形 1 つの形（線と曲線・送り幅・ステムの手がかり） |
| `Type2CharStringEncoder.swift` | 字形の形を CFF の描き方（Type2）にする（重ならない手がかりだけ写す） |
| `CFFWriter.swift` | CFF のフォントを組み立てる（名前・Top DICT・字形の名前・文字の割り当て・字形・Private DICT） |
| `CFFPrimitives.swift` | CFF の部品の書き方（辞書の数・INDEX・字形の描き方の数） |
| `StandardEncodingNames.swift` | Adobe の StandardEncoding（seac の字の番号を名前にする） |
| `Array+SafeIndex.swift` | 範囲外なら nil を返す添字 |
| `ReferenceRewriter.swift` | qpdf の JSON の値の中の参照（"5 0 R"）を、対応表のとおりに付け替える |
| `ObjectCleanupPass.swift` | 圧縮の最後に、すべての部品で重複への参照を付け替え、要らないデータを外す（それまでの段で書き換えた部品にも重ねる） |
| `CompressionSettings.swift` | 圧縮のやり方（構造の圧縮・目標の dpi・JPEG の画質・図の線を減らす・図を画像にする） |
| `FigureRasterization.swift` | 図を画像にするやり方（スイッチ・選んだ図の指紋・150/200/300 dpi。既定はオフ） |
| `FigureScanner.swift` | ページの描画の命令を読み、ページに置かれた図（Form XObject）ごとに描く命令の数・置かれた大きさ・中の部品を数える（Core Graphics） |
| `HeavyFigureFinder.swift` | 図を探して `FigureReport` にする（描画の命令を読むだけ。図は描かない） |
| `FigureReport.swift` | 1 つの PDF の図の一覧と、ページと一体で描かれた重い描画のあるページ |
| `HeavyFigure.swift` | 図 1 つの情報（中身の指紋・ページ・命令の数・大きさ）と、画像にしたときのピクセル数・大きさの目安・効果の有無。重い図の基準（命令 5,000 個以上 または 線や点のデータ 100KB 以上） |
| `FigureRasterizer.swift` | 図だけを 1 ページずつ並べた一時 PDF を qpdf で作り、白い背景のビットマップに描く（縮小表示もここ） |
| `PDFFigureFlattener.swift` | 選んだ図の中身を「枠いっぱいに画像を 1 枚置く」命令に置き換える差し戻しの指定を作る（同じ図が何か所にあっても全部画像になる）。小さくならない図は元のまま |
| `FlateEncoder.swift` | 可逆の圧縮（zlib の形）。圧縮後の大きさを先に知るために自分で圧縮する |
| `VectorThinning.swift` | 図の線を減らすやり方（補助グリッド線・補助目盛を消す・曲線の点を間引く。既定はすべてオフ） |
| `VectorThinningReport.swift` | 図の線を減らすと減る数（消せる線の本数・間引く前後の点の数・小さくなる大きさの目安） |
| `ContentStreamThinner.swift` | 描画の命令の書き換え。`make_compact_pdf.py` の判定を移したもの（20 本以上の繰り返し・文書全体で一番短い目盛・Ramer–Douglas–Peucker で 0.1pt 以内） |
| `PDFVectorThinner.swift` | ページと図（Form XObject）の描画の命令を集めて ContentStreamThinner をかけ、qpdf で差し戻す指定を作る |
| `JPEGQuality.swift` | JPEG の画質の段階（高 0.85・中 0.75・低 0.6・最低 0.5）と目安の割合 |
| `CompressionResult.swift` | 圧縮した結果の数（縮めた画像・画質を下げた画像・元のまま残した画像・消した線と間引いた点・画像にした図・元のまま残した図・外した要らないデータ・まとめた重複・灰色にした画像） |
| `PDFContentAnalyzer.swift` | 大きさの内訳（画像・フォント・その他）と画像の一覧を作る。触れない画像（白黒スキャン・CMYK など）は理由を付ける |
| `PDFContentReport.swift` | 内訳 1 ファイル分と、目安の計算（式による見積もり） |
| `PDFImageInfo.swift` | 画像 1 つ分（形式・ピクセル数・ページ上の大きさと解像度・触れない理由・形式として作り直せるか） |
| `ImagePlacementScanner.swift` | ページの描画の命令を読み、画像がページ上でどの大きさに描かれているかを調べる（図の中の画像もたどる） |
| `QPDFObjectTable.swift` | `qpdf --json` の部品の一覧の読み取り（参照のたどり方・ページの資源） |
| `PipelineFile.swift` | 続けて処理するファイル 1 つ分（場所・暗号化の状態・回し方） |
| `PDFTextExtractor.swift` | 文字の抽出。文字の層は PDFKit でそのまま、層の無いページは頼まれたときだけ OCR。パスワードが要る PDF は qpdf で一時フォルダに解除した写しを読み、すぐ消す（PDFKit は日本語のパスワードを開けないため） |
| `PageText.swift` | 1 ページ分の文字と出どころ（文字の層 / OCR / まだ読んでいない） |
| `PageImageRenderer.swift` | ページを白い背景の画像に描く（300 dpi・長い辺 5000 ピクセルまで）。ページの向きと作業台の回転の指定を反映する |
| `TextRecognizer.swift` | Vision で画像の文字を読む（日本語・英語。ネットワークは使わない） |
| `RecognizedBlock.swift` | Vision が返す文字の塊 1 つ（文字と位置） |
| `OCRLineAssembler.swift` | 文字の塊を、同じ高さのものを 1 行にまとめて左から並べ直す（表の列の順番が崩れないように） |
| `TextExportFormatter.swift` | .txt の中身を作る（ページの見出し・OCR の印・文字の無いページや読んでいないファイルも黙って空にしない） |
| `PDFMerger.swift` | 結合。`qpdf --empty --pages a.pdf b.pdf -- 出力.pdf` |
| `PDFRotator.swift` | 回転。`qpdf 入力 出力 --rotate=+90:1,3` |
| `RotationPlan.swift` | ページごとに「時計回りに何回 90° 回すか」と、それを qpdf の引数にする処理（分けたファイルの分だけ取り出す slice も） |
| `OutputWriter.swift` | 保存の共通処理。入力と同じファイルには保存させない・一時ファイルに作ってから保存先へ移す（失敗しても既存のファイルを壊さない） |
| `PDFDecryptor.swift` | 暗号化の解除。`qpdf --decrypt`。保存先へ移す前に、出力が本当に暗号化なしかを確かめる |
| `PDFEncryptionInspector.swift` | 暗号化の状態を調べる。`qpdf --requires-password` と `qpdf --json --json-key=encrypt` |
| `EncryptionReport.swift` | 調べた結果 1 ファイル分（暗号化なし／制限付き／パスワードが要る・方式・禁止されている操作） |
| `PDFPermission.swift` | 禁止できる操作の一覧と日本語の名前（印刷・コピー・編集など） |
| `QPDFEncryptionJSON.swift` | qpdf の JSON の読み取り（使う部分だけ） |
| `PDFInspector.swift` | PDF を開いてページ数・大きさ・暗号化・しおりの有無を読む（中身は変えない） |
| `PDFFileInfo.swift` | `PDFInspector` が読んだ情報 1 ファイル分 |
| `OperationOutcome.swift` | 保存の結果（保存先・元と新の大きさ・qpdf の警告・警告があったときは出力の検査の結果） |
| `FileSize.swift` | ファイルの大きさの取得と「4.9 MB」のような表示 |
| `EngineError.swift` | エラーの種類と、画面に出す日本語の説明文 |

## Tests/PDFEngineTests/（検査。アプリには入らない）

Xcode では ⌘U。結果は左の「テスト」の欄（◇ の印）に、1 件ごとに ✔ / ✘ で出る。
ターミナルなら `xcodebuild -project LocalPDFTools.xcodeproj -scheme LocalPDFTools test`。
.app に同梱した qpdf で確かめるときは、頭に `TEST_RUNNER_LOCALPDFTOOLS_QPDF=build/LocalPDFTools.app/Contents/Helpers/qpdf` を付ける。

| ファイル | 役割 |
|---|---|
| `MergeTests.swift` | 結合（順番・制限付きの混在・しおりが消えること） |
| `RotateTests.swift` | 回転（ページごと・足し算・大きさ・暗号化を保つこと） |
| `OutputSafetyTests.swift` | 保存の安全（入力と同じ保存先を止める・失敗しても既存のファイルを壊さない） |
| `PDFInspectorTests.swift` | 読み込み（制限付き・パスワードが要る・PDF でない） |
| `EncryptionTests.swift` | 暗号化の判定と解除（ETS 型・パスワード・日本語のパスワード・間違ったパスワード） |
| `VectorThinningTests.swift` | 図の線を減らす（数える・全部・グリッド線だけ・オフなら変わらない・ずれ 0.1pt を超える点は残す） |
| `CompressTests.swift` | 圧縮（解像度の判定・図の中の画像・目安・150/72 dpi・画質だけ・構造だけ・暗号化を保つ・続けて処理・中止） |
| `CompressCleanupTests.swift` | 圧縮でいつも行うこと（要らないデータ・重複・色の無い画像。数・要らないデータが無くなり文書全体の説明は残る・重複が 1 つになる・灰色にするもの/しないもの・描いた見た目がほとんど変わらない・当てはまらない PDF では何もしない） |
| `CleanupSampleFactory.swift` | その検査用の PDF（編集用のデータ・縮小画像・同じ画像 2 つ・灰色/色の可逆の画像・灰色/印鑑入りの JPEG）をバイトで書いて qpdf で整える |
| `FontConversionTests.swift` | Type1 → CFF（作り直す・元の Type1 は無くなる・描いた見た目が同じ・作り直せないフォントは元のまま） |
| `Type1FontFactory.swift` | 検査用の小さな Type1 フォント（flex・seac・手がかりの入れ替え・div などを使う字形）と、それを 2 つの書体で使う PDF |
| `FigureRasterizationTests.swift` | 重い図を画像にする（見つける・軽い図は入らない・小さくなり本文の文字は残る・同じ位置・2 か所・結合しても同じ図と分かる・線を減らすと一緒・縮小表示・暗号化を保つ） |
| `FigureSampleFactory.swift` | 検査用の論文風 PDF（散布図を Form XObject にして本文の下に置く）を文字で書いて qpdf で整える |
| `TextExtractionTests.swift` | 文字の抽出（文字の層・層なし・OCR の日本語と英語・向きを直して読む・画像の大きさ・コピー禁止の PDF・日本語のパスワード・行の並べ直し・.txt の形） |
| `QPDFRunnerTests.swift` | qpdf の呼び出し（途中で落ちたら終了コードとして返さずエラーにする・普通の終了コードはそのまま返す） |
| `PipelineTests.swift` | 続けて処理（一度にした結果 = 1 つずつ・結合の後に回す・パスワードは要るときだけ聞く・やめたら何も残らない） |
| `TestWorkspace.swift` | テスト 1 件分の作業場所（一時フォルダ・見本の PDF・使う qpdf）。終わったら消す |
| `SamplePDFFactory.swift` | 検査に使う PDF を合成する（個人の書類は使わない）。画像入り（300 ppi の JPEG・150 ppi の灰色）と、それを縮めて図として置いたもの、matplotlib の対数軸の図に似せたもの、文字入り（日本語・英語）、スキャン風（文字を画像にしたもの）も |
| `SampleError.swift` | 見本の PDF を作れなかったときのエラー |
