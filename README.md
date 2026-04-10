# Claude Code + Qwen3-Coder-Next セットアップガイド

Claude Code 上で **Qwen3-Coder-Next**（Alibaba製 80B MoEコーディングモデル）を使用するためのセットアップガイドです。

**claude-code-router (ccr)** を中継プロキシとして使用し、OpenRouter 経由で Qwen に接続します。

```
Claude Code → ccr (localhost:3456) → OpenRouter → Qwen3-Coder-Next
               ベータヘッダー変換          プロバイダー中継
               API形式変換
```

## なぜ ccr が必要なのか

Claude Code は内部的に Anthropic Messages API 形式でリクエストを送信し、`context-management-2025-06-27` などのベータヘッダーを付与します。OpenRouter に直接接続するとこのヘッダーが処理できず **400 エラー** になります。

ccr はこのヘッダーを自動的にフィルタリング・変換し、Anthropic 形式を OpenAI Chat Completions 形式に変換してから OpenRouter に転送します。

## 前提条件

- **Claude Code** がインストール済みであること（Max プランまたは API キー）
- **Node.js 18 以上** がインストール済みであること
- **OpenRouter アカウント** とクレジット残高があること

## セットアップ手順

### 1. OpenRouter アカウント準備

1. https://openrouter.ai にアクセスし、アカウントを作成
2. https://openrouter.ai/settings/keys で API キーを生成（形式: `sk-or-v1-...`）
3. https://openrouter.ai/settings/credits でクレジットを追加（$5 程度で十分テスト可能）

### 2. ccr のインストール

```bash
npm install -g @musistudio/claude-code-router
```

インストール確認:

```bash
ccr -v
# => claude-code-router version: 2.x.x
```

### 3. 環境変数の設定

OpenRouter の API キーを環境変数に設定します。

**Windows (PowerShell):**

```powershell
[System.Environment]::SetEnvironmentVariable("OPENROUTER_API_KEY", "sk-or-v1-あなたのキー", "User")
```

**macOS / Linux:**

```bash
echo 'export OPENROUTER_API_KEY="sk-or-v1-あなたのキー"' >> ~/.bashrc
source ~/.bashrc
```

### 4. 設定ファイルの配置

`config.json` を ccr の設定ディレクトリにコピーします。

**Windows:**

```powershell
Copy-Item .\config.json "$env:USERPROFILE\.claude-code-router\config.json"
```

**macOS / Linux:**

```bash
mkdir -p ~/.claude-code-router
cp config.json ~/.claude-code-router/config.json
```

### 5. ccr の起動

```bash
ccr start
```

状態確認:

```bash
ccr status
# => Status: Running / Port: 3456
```

### 6. Qwen モードで Claude Code を起動

```bash
ccr code --name "Qwen3-Coder-Next"
```

これで Claude Code が ccr 経由で起動し、全リクエストが Qwen3-Coder-Next にルーティングされます。ターミナルタイトルに「Qwen3-Coder-Next」と表示されます。

## 使い分け

| やりたいこと | コマンド |
|---|---|
| **Claude（Anthropic 直接）** | `claude` |
| **Qwen3-Coder-Next（ccr 経由）** | `ccr code --name "Qwen3-Coder-Next"` |

両方のターミナルを同時に開いて並行使用できます。`ccr code` は環境変数をそのプロセスにのみ設定するため、通常の `claude` コマンドには影響しません。

## 動作確認

### Qwen が使われているか確認する方法

**方法 1: ログを確認**

```bash
# 最新ログの末尾を表示（Windows）
Get-Content ~/.claude-code-router/logs/*.log -Tail 20

# macOS / Linux
tail -20 ~/.claude-code-router/logs/*.log
```

ログに `"model": "qwen/qwen3-coder-next"` と表示されていれば OK です。

**方法 2: Web UI で監視**

```bash
ccr ui
```

ブラウザが開き、リクエストのルーティング状況をリアルタイムで確認できます。

## ccr 管理コマンド

| コマンド | 説明 |
|---------|------|
| `ccr start` | サーバー起動 |
| `ccr stop` | サーバー停止 |
| `ccr restart` | 再起動（設定変更後） |
| `ccr status` | 状態確認 |
| `ccr code` | ccr 経由で Claude Code 起動 |
| `ccr ui` | Web UI（リクエスト監視） |
| `ccr model` | 対話式モデル選択・設定 |

## モデルの追加

`config.json` の `models` 配列にモデル ID を追加し、`ccr restart` で反映します。

```json
{
  "Providers": [
    {
      "name": "openrouter",
      "models": [
        "qwen/qwen3-coder-next",
        "google/gemini-2.5-pro-preview",
        "deepseek/deepseek-r1"
      ]
    }
  ]
}
```

利用可能なモデルは https://openrouter.ai/models で確認できます。

## トラブルシューティング

### 402 エラー（クレジット不足）

```
Error: This request requires more credits
```

OpenRouter のクレジットを追加してください: https://openrouter.ai/settings/credits

Qwen3-Coder-Next の料金は入力 $0.12/1M トークン、出力 $0.75/1M トークンです。会話が長くなるとコンテキスト全体が課金対象になるため、定期的にセッションを新しく始めることを推奨します。

### 400 エラー（ccr 未経由）

```
Error: No endpoints available that support context-management
```

ccr を経由せずに OpenRouter に直接接続しています。`ccr code` コマンドで起動してください。

### ccr が起動しない

```bash
# ポート 3456 が使用中か確認
# Windows
netstat -an | findstr 3456

# macOS / Linux
lsof -i :3456
```

ポートが占有されている場合は `config.json` の `PORT` を変更してください。

### 環境変数が読めない

ccr の設定ファイル内で `$OPENROUTER_API_KEY` を参照しているため、環境変数が未設定だとエラーになります。

```bash
# 確認
echo $OPENROUTER_API_KEY
```

空の場合は「3. 環境変数の設定」を再実行してください。Windows の場合、設定後に **新しいターミナル** を開く必要があります。

## Qwen3-Coder-Next について

| 項目 | 値 |
|------|-----|
| 開発元 | Alibaba Cloud (Qwen Team) |
| パラメータ | 80B（活性化: 3B、MoE 方式） |
| コンテキスト長 | 256K tokens |
| 料金（OpenRouter） | 入力 $0.12/1M, 出力 $0.75/1M |
| ベンチマーク | SWE-Bench Verified: 70.6% |
| 特徴 | コーディングエージェント特化、512 エキスパートから 10 を動的選択 |

## ライセンス

このセットアップガイドは自由に配布・改変できます。

## 参考リンク

- [claude-code-router (GitHub)](https://github.com/musistudio/claude-code-router)
- [OpenRouter](https://openrouter.ai)
- [Qwen3-Coder-Next (HuggingFace)](https://huggingface.co/Qwen/Qwen3-Coder-Next)
- [Claude Code](https://claude.com/claude-code)
