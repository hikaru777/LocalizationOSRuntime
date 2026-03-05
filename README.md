# LocalizationOSRuntime

**LocalizationOS** と連携して、アプリ内のローカライズキー使用状況をリアルタイムに追跡する軽量 Runtime SDK です。

Debug ビルドでのみ動作し、Release ビルドではすべての API がゼロオーバーヘッドのパススルーになります。

---

## 目次

- [特徴](#特徴)
- [要件](#要件)
- [インストール](#インストール)
  - [Swift Package Manager（推奨）](#swift-package-manager推奨)
  - [Single File（SPM なし）](#single-filespm-なし)
  - [ローカルパッケージとして追加](#ローカルパッケージとして追加)
- [クイックスタート](#クイックスタート)
- [API リファレンス](#api-リファレンス)
  - [LocText](#loctext)
  - [LocString](#locstring)
  - [Text(loc:)](#textloc)
  - [RuntimeCollector](#runtimecollector)
  - [RuntimeConfiguration](#runtimeconfiguration)
  - [RuntimeEvent](#runtimeevent)
  - [RuntimeTransport](#runtimetransport)
- [アーキテクチャ](#アーキテクチャ)
- [移行ガイド](#移行ガイド)
  - [NSLocalizedString からの移行](#nslocalizedstring-からの移行)
  - [SwiftUI Text からの移行](#swiftui-text-からの移行)
  - [String(localized:) からの移行](#stringlocalized-からの移行)
- [高度な設定](#高度な設定)
  - [カスタム Configuration](#カスタム-configuration)
  - [手動フラッシュ](#手動フラッシュ)
- [仕組み](#仕組み)
- [トラブルシューティング](#トラブルシューティング)
- [ライセンス](#ライセンス)

---

## 特徴

- **ゼロオーバーヘッド** — Release ビルドでは `#if DEBUG` により全トラッキングコードが除外されます
- **ドロップイン置換** — `NSLocalizedString` / `Text("key")` を数文字の変更で移行可能
- **自動ディスカバリー** — Bonjour (`_localizationos._tcp`) で LocalizationOS を自動検出
- **バッファリング & バッチ送信** — イベントを 50 件またはインターバル（2秒）ごとにバッチ送信
- **Sendable & Actor 安全** — Swift 6 の Strict Concurrency に完全対応
- **マルチプラットフォーム** — iOS 16+ / macOS 14+ をサポート

---

## 要件

| 項目 | 最小バージョン |
|------|---------------|
| Swift | 6.0 |
| iOS | 16.0 |
| macOS | 14.0 |
| Xcode | 16.0 |

---

## インストール

### Swift Package Manager（推奨）

#### Xcode から追加

1. Xcode で対象プロジェクトを開く
2. **File → Add Package Dependencies...** を選択
3. 検索バーに以下の URL を入力:

```
https://github.com/hikaru777/LocalizationOSRuntime.git
```

4. **Dependency Rule** で `Up to Next Major Version` — `1.0.0` を選択
5. **Add Package** をクリック

#### Package.swift から追加

`Package.swift` の `dependencies` に追加:

```swift
dependencies: [
    .package(url: "https://github.com/hikaru777/LocalizationOSRuntime.git", from: "1.0.0")
]
```

ターゲットの `dependencies` にも追加:

```swift
.target(
    name: "YourApp",
    dependencies: [
        .product(name: "LocalizationOSRuntime", package: "LocalizationOSRuntime")
    ]
)
```

### Single File（SPM なし）

SPM を使わず、ソースファイル 1 つをプロジェクトにドロップするだけで導入できます。モジュール分割をしていないシンプルなプロジェクトに最適です。

1. [`SingleFile/LocalizationOSRuntime.swift`](SingleFile/LocalizationOSRuntime.swift) をダウンロード
2. Xcode のプロジェクトナビゲーターにドラッグ&ドロップ
3. ターゲットメンバーシップにチェックを入れる

**`import LocalizationOSRuntime` は不要です。** ファイルがプロジェクトに含まれていれば、`LocText` / `LocString` / `Text(loc:)` がそのまま使えます。

```swift
// import 不要 — そのまま使える
struct ContentView: View {
    var body: some View {
        LocText("hello_world")
    }
}
```

---

### ローカルパッケージとして追加

開発中やフォークして使う場合:

```swift
dependencies: [
    .package(path: "../LocalizationOSRuntime")
]
```

---

## クイックスタート

### 1. インポート

```swift
import LocalizationOSRuntime
```

### 2. ローカライズ呼び出しを置換

```swift
// SwiftUI — LocText を使う（推奨）
LocText("welcome_message")

// SwiftUI — Text extension を使う
Text(loc: "welcome_message")

// UIKit / ロジック層 — LocString を使う
let greeting = LocString("greeting")
label.text = greeting.localizedValue
```

### 3. アプリを Debug ビルドで実行

**これだけで完了です。** 追加の設定は不要です。

SDK は Debug ビルド時に自動的に有効化され、使用されたキーを LocalizationOS に送信します。Release ビルドでは一切のトラッキングコードが含まれません。

---

## API リファレンス

### LocText

SwiftUI の `Text` をドロップイン置換するビューです。表示時にキーの使用を自動記録します。

```swift
public struct LocText: View {
    public init(_ key: String, tableName: String? = nil, bundle: Bundle? = nil)
}
```

**パラメータ:**

| パラメータ | 型 | デフォルト | 説明 |
|-----------|-----|----------|------|
| `key` | `String` | — | ローカライズキー |
| `tableName` | `String?` | `nil` | `.strings` / `.stringsdict` テーブル名。`nil` の場合 `Localizable.strings` を使用 |
| `bundle` | `Bundle?` | `nil` | リソースバンドル。`nil` の場合 `Bundle.main` を使用 |

**使用例:**

```swift
// 基本的な使い方
LocText("hello_world")

// テーブル指定
LocText("error_network", tableName: "Errors")

// カスタムバンドル
LocText("feature_title", bundle: .module)

// SwiftUI モディファイア適用可能
LocText("title")
    .font(.largeTitle)
    .foregroundStyle(.primary)
    .bold()
```

**動作:**
- `onAppear` 時に `RuntimeCollector.shared.record()` を呼び出し
- 内部で `Bundle.localizedString(forKey:value:table:)` を使用して翻訳を解決
- Debug ビルドのみ記録。Release ビルドではただの `Text` と同等

---

### LocString

`NSLocalizedString` をドロップイン置換する構造体です。初期化時にキーの使用を自動記録します。

```swift
public struct LocString: Sendable, CustomStringConvertible, ExpressibleByStringLiteral {
    public let key: String
    public let localizedValue: String

    public init(_ key: String, tableName: String? = nil, bundle: Bundle? = nil)
    public init(stringLiteral value: String)

    public var description: String  // → localizedValue
}
```

**パラメータ:**

| パラメータ | 型 | デフォルト | 説明 |
|-----------|-----|----------|------|
| `key` | `String` | — | ローカライズキー |
| `tableName` | `String?` | `nil` | テーブル名 |
| `bundle` | `Bundle?` | `nil` | リソースバンドル |

**プロパティ:**

| プロパティ | 型 | 説明 |
|-----------|-----|------|
| `key` | `String` | 元のローカライズキー |
| `localizedValue` | `String` | 解決済みの翻訳文字列 |
| `description` | `String` | `localizedValue` と同値（`CustomStringConvertible`） |

**使用例:**

```swift
// 基本的な使い方
let greeting = LocString("greeting")
print(greeting.localizedValue)  // → "こんにちは"
print(greeting)                 // → "こんにちは" (CustomStringConvertible)

// String Interpolation で使用
let message = "Result: \(LocString("success_message"))"

// ExpressibleByStringLiteral — 変数の型を指定して使う
let title: LocString = "welcome_title"

// UIKit で使用
label.text = LocString("button_title").localizedValue

// テーブル指定
let error = LocString("timeout", tableName: "Errors")
```

**特性:**
- `Sendable` — actor 間で安全に渡せます
- `CustomStringConvertible` — `String` として直接使用可能
- `ExpressibleByStringLiteral` — 文字列リテラルから初期化可能
- 初期化時（`init` 内）でキー使用を記録

---

### Text(loc:)

SwiftUI `Text` の拡張イニシャライザです。既存コードへの変更を最小限にしたい場合に使用します。

```swift
extension Text {
    public init(loc key: String, tableName: String? = nil, bundle: Bundle? = nil)
}
```

**使用例:**

```swift
// Before（トラッキングなし）
Text("welcome_message")

// After（トラッキングあり — 変更箇所: "loc: " の追加のみ）
Text(loc: "welcome_message")

// テーブル指定
Text(loc: "error_title", tableName: "Errors")

// モディファイアも通常通り使用可能
Text(loc: "subtitle")
    .font(.subheadline)
    .foregroundStyle(.secondary)
```

> **Note:** `LocText` と `Text(loc:)` の違い — `LocText` は `onAppear` で記録するため画面表示時のみカウント。`Text(loc:)` は `init` 時に記録するため、ビュー構築のたびにカウントされます。正確な使用状況を取りたい場合は `LocText` を推奨します。

---

### RuntimeCollector

キー使用イベントの収集・バッファリング・送信を管理するシングルトン Actor です。

```swift
public actor RuntimeCollector {
    public static let shared: RuntimeCollector

    public func configure(_ configuration: RuntimeConfiguration)
    public func record(key: String, displayedText: String, viewName: String? = nil)
}
```

**メソッド:**

#### `configure(_:)`

SDK の動作設定を変更します。通常は呼び出す必要はありません（デフォルト設定で自動動作）。

```swift
// カスタム設定を適用
await RuntimeCollector.shared.configure(
    RuntimeConfiguration(
        isEnabled: true,
        hostName: "192.168.1.100",
        port: 8940,
        bundleIdentifier: "com.example.myapp"
    )
)
```

#### `record(key:displayedText:viewName:)`

キー使用イベントを手動で記録します。通常は `LocText` / `LocString` / `Text(loc:)` が自動的に呼び出すため、直接使用する必要はありません。

```swift
// 手動でキー使用を記録（上級者向け）
await RuntimeCollector.shared.record(
    key: "custom_key",
    displayedText: "翻訳済みテキスト",
    viewName: "SettingsScreen"
)
```

**内部動作:**
- イベントをバッファに蓄積
- バッファが **50 件**に達するか、**2 秒間隔**でフラッシュ
- `RuntimeTransport` 経由で LocalizationOS に送信
- Release ビルドでは `configure` / `record` ともに即座に return（no-op）

---

### RuntimeConfiguration

SDK の動作パラメータを定義する構造体です。

```swift
public struct RuntimeConfiguration: Sendable {
    public let isEnabled: Bool
    public let hostName: String
    public let port: UInt16
    public let bundleIdentifier: String

    public init(
        isEnabled: Bool = true,
        hostName: String = "localhost",
        port: UInt16 = 8940,
        bundleIdentifier: String = Bundle.main.bundleIdentifier ?? "unknown"
    )

    public static let `default`: RuntimeConfiguration
}
```

**プロパティ:**

| プロパティ | 型 | デフォルト | 説明 |
|-----------|-----|----------|------|
| `isEnabled` | `Bool` | `true` | SDK の有効/無効 |
| `hostName` | `String` | `"localhost"` | LocalizationOS のホスト名（Bonjour 使用時は無視） |
| `port` | `UInt16` | `8940` | 通信ポート番号 |
| `bundleIdentifier` | `String` | `Bundle.main.bundleIdentifier` | アプリの識別子（イベント送信に付与） |

---

### RuntimeEvent

1 回のキー使用を表現するイベントモデルです。

```swift
public struct RuntimeEvent: Sendable, Codable {
    public let key: String
    public let displayedText: String
    public let viewName: String?
    public let timestamp: Date

    public init(
        key: String,
        displayedText: String,
        viewName: String? = nil,
        timestamp: Date = Date()
    )
}
```

**プロパティ:**

| プロパティ | 型 | 説明 |
|-----------|-----|------|
| `key` | `String` | ローカライズキー（例: `"welcome_message"`） |
| `displayedText` | `String` | 解決済みの翻訳テキスト（例: `"ようこそ"`） |
| `viewName` | `String?` | キーが使用された画面名（オプション） |
| `timestamp` | `Date` | イベント発生日時 |

---

### RuntimeTransport

Bonjour を使用して LocalizationOS と通信するトランスポート層です。内部で使用されるため、直接操作する必要はありません。

**通信プロトコル:**
- **ディスカバリー**: Bonjour サービス `_localizationos._tcp` を自動検出
- **プロトコル**: TCP
- **フォーマット**: 4 バイト長プレフィックス（Big Endian） + JSON ペイロード

**ペイロード構造:**

```json
{
    "bundleIdentifier": "com.example.myapp",
    "events": [
        {
            "key": "welcome_message",
            "displayedText": "Welcome!",
            "viewName": "HomeScreen",
            "timestamp": "2026-03-06T12:00:00Z"
        }
    ]
}
```

---

## アーキテクチャ

```
┌─────────────────────────────────────────────────────────┐
│                     Your App (Debug)                     │
│                                                          │
│  LocText("key")  LocString("key")  Text(loc: "key")    │
│       │               │                  │               │
│       └───────────────┼──────────────────┘               │
│                       ▼                                  │
│              RuntimeCollector (Actor)                     │
│              ┌────────────────────┐                      │
│              │ Buffer (≤50 events)│                      │
│              │ Flush interval: 2s │                      │
│              └────────┬───────────┘                      │
│                       ▼                                  │
│              RuntimeTransport (Actor)                    │
│              ┌────────────────────┐                      │
│              │ Bonjour Discovery  │                      │
│              │ TCP Connection     │                      │
│              │ JSON + LengthPrefix│                      │
│              └────────┬───────────┘                      │
│                       │                                  │
└───────────────────────┼──────────────────────────────────┘
                        │ TCP
                        ▼
┌───────────────────────────────────────────┐
│           LocalizationOS (Mac App)        │
│  ┌─────────────────────────────────────┐  │
│  │ Bonjour Listener                    │  │
│  │ _localizationos._tcp               │  │
│  │                                     │  │
│  │ → Preview Lab: Live Key Tracking    │  │
│  │ → Unused Key Detection              │  │
│  └─────────────────────────────────────┘  │
└───────────────────────────────────────────┘
```

**Release ビルドでの動作:**

```
┌─────────────────────────────────────────────┐
│              Your App (Release)              │
│                                              │
│  LocText("key")  →  Text(localizedString)   │
│  LocString("key") →  Plain localized string │
│  Text(loc: "key") →  Text(localizedString)  │
│                                              │
│  ※ RuntimeCollector / Transport は           │
│    #if DEBUG で完全除外                       │
│    → ゼロオーバーヘッド                       │
└─────────────────────────────────────────────┘
```

---

## 移行ガイド

### NSLocalizedString からの移行

```swift
// Before
let title = NSLocalizedString("settings_title", comment: "Settings screen title")

// After
let title = LocString("settings_title").localizedValue
```

`LocString` は `CustomStringConvertible` に準拠しているため、`String` が期待される多くの場面でそのまま使えます:

```swift
let title = LocString("settings_title")
print(title)                    // ✅ CustomStringConvertible
navigationItem.title = "\(title)" // ✅ String Interpolation
```

### SwiftUI Text からの移行

**方法 A: LocText（推奨）**

```swift
// Before
Text("welcome_message")

// After
LocText("welcome_message")
```

**方法 B: Text(loc:) — 最小差分**

```swift
// Before
Text("welcome_message")

// After — 4文字追加するだけ
Text(loc: "welcome_message")
```

### String(localized:) からの移行

```swift
// Before
let text = String(localized: "greeting")

// After
let text = LocString("greeting").localizedValue
```

---

## 高度な設定

### カスタム Configuration

デフォルトでは追加設定なしで動作しますが、必要に応じてカスタマイズできます:

```swift
// App 起動時（例: AppDelegate / @main App の init）
#if DEBUG
Task {
    await RuntimeCollector.shared.configure(
        RuntimeConfiguration(
            isEnabled: true,
            hostName: "192.168.1.50",  // リモートマシン上の LocalizationOS
            port: 8940,
            bundleIdentifier: "com.example.myapp"
        )
    )
}
#endif
```

### SDK を無効化する

テスト時など、一時的にトラッキングを無効化したい場合:

```swift
#if DEBUG
Task {
    await RuntimeCollector.shared.configure(
        RuntimeConfiguration(isEnabled: false)
    )
}
#endif
```

---

## 仕組み

1. **キー使用の記録** — `LocText` / `LocString` / `Text(loc:)` が使われると、`RuntimeCollector` にイベントが送信されます
2. **バッファリング** — イベントは内部バッファに蓄積されます（最大 50 件）
3. **フラッシュ** — バッファが満杯になるか、2 秒ごとの定期フラッシュでイベントが送信されます
4. **Bonjour ディスカバリー** — `RuntimeTransport` が `_localizationos._tcp` サービスを自動検出します
5. **TCP 送信** — 検出されたエンドポイントに長さプレフィックス付き JSON でイベントを送信します
6. **LocalizationOS が受信** — Preview Lab でリアルタイムにキー使用状況が表示されます

### Release ビルドでの安全性

すべてのトラッキングロジックは `#if DEBUG` で囲まれています:

- `RuntimeCollector` — `configure()` と `record()` が空の実装になります
- `RuntimeTransport` — `init` と `send()` が空の実装になります
- `LocText` — `onAppear` 内のトラッキングコードが除外されます
- `LocString` — `init` 内のトラッキングコードが除外されます
- `Text(loc:)` — `init` 内のトラッキングコードが除外されます

**バイナリサイズへの影響はほぼゼロです。**

---

## トラブルシューティング

### LocalizationOS に接続できない

| 原因 | 対処法 |
|------|--------|
| 同一ネットワーク上にない | アプリと LocalizationOS を同じ Wi-Fi / ネットワークに接続してください |
| LocalizationOS が起動していない | LocalizationOS を起動し、プロジェクトを開いてください |
| Release ビルドで実行している | Debug ビルド（`⌘R`）で実行してください |
| ファイアウォールがブロック | macOS のファイアウォール設定でポート 8940 と Bonjour を許可してください |

### キーが記録されない

| 原因 | 対処法 |
|------|--------|
| `Text("key")` をそのまま使っている | `LocText("key")` または `Text(loc: "key")` に置換してください |
| ビューが表示されていない | `LocText` は `onAppear` で記録するため、画面に表示される必要があります |
| バッファがフラッシュされていない | 最大 2 秒のラグがあります。少し待ってから確認してください |

### ビルドエラー

| エラー | 対処法 |
|-------|--------|
| `No such module 'LocalizationOSRuntime'` | SPM パッケージが正しく追加されているか確認してください |
| Swift 6 concurrency エラー | SDK は Swift 6 の Strict Concurrency に対応済みです。プロジェクトの Swift 言語バージョンを確認してください |

---

## ライセンス

MIT License

Copyright (c) 2026 LocalizationOS

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
