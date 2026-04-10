#!/bin/bash
# Claude Code + Qwen3-Coder-Next セットアップスクリプト (macOS / Linux)
# 使い方: chmod +x setup.sh && ./setup.sh

set -e

echo ""
echo "=== Claude Code + Qwen3-Coder-Next Setup ==="
echo ""

# 1. Node.js チェック
echo "[1/5] Node.js の確認..."
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    echo "  OK: Node.js $NODE_VERSION"
else
    echo "  ERROR: Node.js がインストールされていません"
    echo "  https://nodejs.org からインストールしてください（v18以上推奨）"
    exit 1
fi

# 2. ccr インストール
echo "[2/5] claude-code-router のインストール..."
if command -v ccr &> /dev/null; then
    CCR_VERSION=$(ccr -v 2>&1 | head -1)
    echo "  OK: $CCR_VERSION (既にインストール済み)"
else
    echo "  インストール中..."
    npm install -g @musistudio/claude-code-router
    echo "  OK: インストール完了"
fi

# 3. APIキー設定
echo "[3/5] OpenRouter API キーの設定..."
if [ -n "$OPENROUTER_API_KEY" ]; then
    echo "  OK: OPENROUTER_API_KEY は既に設定済み"
else
    echo ""
    echo "  OpenRouter の API キーが必要です。"
    echo "  取得先: https://openrouter.ai/settings/keys"
    echo ""
    read -p "  API キーを入力 (sk-or-v1-...): " API_KEY

    if [[ "$API_KEY" == sk-or-v1-* ]]; then
        # .bashrc と .zshrc の両方に追加
        for RC_FILE in ~/.bashrc ~/.zshrc; do
            if [ -f "$RC_FILE" ]; then
                if ! grep -q "OPENROUTER_API_KEY" "$RC_FILE"; then
                    echo "export OPENROUTER_API_KEY=\"$API_KEY\"" >> "$RC_FILE"
                    echo "  追加: $RC_FILE"
                fi
            fi
        done
        export OPENROUTER_API_KEY="$API_KEY"
        echo "  OK: OPENROUTER_API_KEY を設定しました"
        echo "  注意: 新しいターミナルを開くと自動で読み込まれます"
    else
        echo "  ERROR: 無効なキー形式です (sk-or-v1- で始まる必要があります)"
        exit 1
    fi
fi

# 4. 設定ファイル配置
echo "[4/5] 設定ファイルの配置..."
CONFIG_DIR="$HOME/.claude-code-router"
CONFIG_PATH="$CONFIG_DIR/config.json"
mkdir -p "$CONFIG_DIR"

if [ -f "$CONFIG_PATH" ]; then
    read -p "  config.json は既に存在します。上書きしますか？ (y/N): " OVERWRITE
    if [ "$OVERWRITE" = "y" ] || [ "$OVERWRITE" = "Y" ]; then
        cp ./config.json "$CONFIG_PATH"
        echo "  OK: config.json を上書きしました"
    else
        echo "  SKIP: 既存の config.json を保持"
    fi
else
    cp ./config.json "$CONFIG_PATH"
    echo "  OK: config.json を配置しました"
fi

# 5. ccr 起動テスト
echo "[5/5] ccr の起動テスト..."
ccr stop 2>/dev/null || true
ccr start 2>/dev/null
sleep 2

if ccr status 2>&1 | grep -q "Running"; then
    echo "  OK: ccr が起動しました (port 3456)"
else
    echo "  WARNING: ccr の起動を確認できませんでした"
    echo "  手動で 'ccr start' を実行してください"
fi

# 完了
echo ""
echo "=== セットアップ完了 ==="
echo ""
echo "使い方:"
echo "  Claude (Anthropic直接):  claude"
echo "  Qwen (ccr経由):          ccr code --name \"Qwen3-Coder-Next\""
echo ""
echo "管理コマンド:"
echo "  ccr status   - 状態確認"
echo "  ccr stop     - 停止"
echo "  ccr restart  - 再起動"
echo "  ccr ui       - Web UI (リクエスト監視)"
echo ""
