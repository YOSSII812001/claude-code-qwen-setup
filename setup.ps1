# Claude Code + Qwen3-Coder-Next セットアップスクリプト (Windows)
# 使い方: PowerShell で .\setup.ps1 を実行

param(
    [string]$ApiKey
)

Write-Host ""
Write-Host "=== Claude Code + Qwen3-Coder-Next Setup ===" -ForegroundColor Cyan
Write-Host ""

# 1. Node.js チェック
Write-Host "[1/5] Node.js の確認..." -ForegroundColor Yellow
$nodeVersion = node --version 2>$null
if (-not $nodeVersion) {
    Write-Host "  ERROR: Node.js がインストールされていません" -ForegroundColor Red
    Write-Host "  https://nodejs.org からインストールしてください（v18以上推奨）" -ForegroundColor Red
    exit 1
}
Write-Host "  OK: Node.js $nodeVersion" -ForegroundColor Green

# 2. ccr インストール
Write-Host "[2/5] claude-code-router のインストール..." -ForegroundColor Yellow
$ccrVersion = ccr -v 2>$null
if ($ccrVersion) {
    Write-Host "  OK: $ccrVersion (既にインストール済み)" -ForegroundColor Green
} else {
    Write-Host "  インストール中..."
    npm install -g @musistudio/claude-code-router
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  ERROR: インストールに失敗しました" -ForegroundColor Red
        exit 1
    }
    Write-Host "  OK: インストール完了" -ForegroundColor Green
}

# 3. APIキー設定
Write-Host "[3/5] OpenRouter API キーの設定..." -ForegroundColor Yellow
$existingKey = [System.Environment]::GetEnvironmentVariable("OPENROUTER_API_KEY", "User")
if ($existingKey) {
    Write-Host "  OK: OPENROUTER_API_KEY は既に設定済み" -ForegroundColor Green
} else {
    if (-not $ApiKey) {
        Write-Host ""
        Write-Host "  OpenRouter の API キーが必要です。" -ForegroundColor White
        Write-Host "  取得先: https://openrouter.ai/settings/keys" -ForegroundColor White
        Write-Host ""
        $ApiKey = Read-Host "  API キーを入力 (sk-or-v1-...)"
    }
    if ($ApiKey -match "^sk-or-v1-") {
        [System.Environment]::SetEnvironmentVariable("OPENROUTER_API_KEY", $ApiKey, "User")
        $env:OPENROUTER_API_KEY = $ApiKey
        Write-Host "  OK: OPENROUTER_API_KEY を設定しました" -ForegroundColor Green
    } else {
        Write-Host "  ERROR: 無効なキー形式です (sk-or-v1- で始まる必要があります)" -ForegroundColor Red
        exit 1
    }
}

# 4. 設定ファイル配置
Write-Host "[4/5] 設定ファイルの配置..." -ForegroundColor Yellow
$configDir = "$env:USERPROFILE\.claude-code-router"
$configPath = "$configDir\config.json"
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
}
if (Test-Path $configPath) {
    Write-Host "  config.json は既に存在します。上書きしますか？ (y/N)" -ForegroundColor White
    $overwrite = Read-Host
    if ($overwrite -eq "y" -or $overwrite -eq "Y") {
        Copy-Item ".\config.json" $configPath -Force
        Write-Host "  OK: config.json を上書きしました" -ForegroundColor Green
    } else {
        Write-Host "  SKIP: 既存の config.json を保持" -ForegroundColor Yellow
    }
} else {
    Copy-Item ".\config.json" $configPath
    Write-Host "  OK: config.json を配置しました" -ForegroundColor Green
}

# 5. ccr 起動テスト
Write-Host "[5/5] ccr の起動テスト..." -ForegroundColor Yellow
ccr stop 2>$null | Out-Null
ccr start 2>$null
Start-Sleep -Seconds 2
$status = ccr status 2>&1
if ($status -match "Running") {
    Write-Host "  OK: ccr が起動しました (port 3456)" -ForegroundColor Green
} else {
    Write-Host "  WARNING: ccr の起動を確認できませんでした" -ForegroundColor Yellow
    Write-Host "  手動で 'ccr start' を実行してください" -ForegroundColor Yellow
}

# 完了
Write-Host ""
Write-Host "=== セットアップ完了 ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "使い方:" -ForegroundColor White
Write-Host "  Claude (Anthropic直接):  claude" -ForegroundColor White
Write-Host "  Qwen (ccr経由):          ccr code --name `"Qwen3-Coder-Next`"" -ForegroundColor Green
Write-Host ""
Write-Host "管理コマンド:" -ForegroundColor White
Write-Host "  ccr status   - 状態確認" -ForegroundColor White
Write-Host "  ccr stop     - 停止" -ForegroundColor White
Write-Host "  ccr restart  - 再起動" -ForegroundColor White
Write-Host "  ccr ui       - Web UI (リクエスト監視)" -ForegroundColor White
Write-Host ""
