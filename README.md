# Claude Code Portable Config

一套可安全搬移到 Linux 的 Claude Code 全域設定。Repository 只保存可公開、可重建的規則與安裝資訊，不保存任何登入狀態、Token、Session、個人 Email、組織識別碼或機器專屬 Cache。

## 包含內容

- `templates/CLAUDE.md.tmpl`：全域工作規則模板；安裝時替換 Git 作者名稱與 GitHub 帳號。
- `config/settings.portable.json`：可攜的 Claude Code 使用者設定。
- `rules/pstack-models.md`：pstack 模型與工作量設定。
- `install.sh`：備份既有設定、合併可攜設定並重新安裝 Plugins。
- `scripts/audit-public.sh`：提交前的基本敏感資訊掃描。

## 刻意排除

- `~/.claude.json`
- `~/.claude/projects/`、Session 與 Conversation History
- OAuth、API Key、Token、Cookie、MCP 憑證與 `.env`
- `~/.claude/plugins/cache/` 與下載後的第三方 Plugin 原始碼
- `~/.claude/skills/synced/` 及其中的帳戶／組織識別碼
- Windows 絕對路徑、安裝時間與本機識別資訊

第三方 Skills 不複製進本 Repository。安裝腳本會從其原始 Marketplace 重新安裝：

- `pstack@cursor-plugins`
- `security-guidance@claude-plugins-official`
- `document-skills@anthropic-agent-skills`

## Linux 安裝

### 1. 安裝 Claude Code

依照 Claude Code 官方安裝方式：

```bash
curl -fsSL https://claude.ai/install.sh | bash
exec "$SHELL" -l
claude --version
claude auth login
```

### 2. 下載本 Repository

```bash
git clone https://github.com/<YOUR_GITHUB_USERNAME>/claude-code-portable-config.git
cd claude-code-portable-config
```

### 3. 先執行公開內容掃描

```bash
./scripts/audit-public.sh
```

### 4. 安裝全域設定與 Plugins

```bash
./install.sh \
  --git-name "<YOUR_GIT_AUTHOR_NAME>" \
  --github-user "<YOUR_GITHUB_USERNAME>"
```

安裝腳本不會修改 Git 設定，也不會替你登入任何帳號。請另外設定已驗證的 GitHub Email，建議使用 GitHub noreply Email：

```bash
git config --global user.name "<YOUR_GIT_AUTHOR_NAME>"
git config --global user.email "<YOUR_GITHUB_NOREPLY_EMAIL>"
```

### 5. 驗證

```bash
./tests/smoke.sh
claude --version
claude plugin list
claude doctor
```

啟動 Claude Code 後執行 `/status`，確認 `User settings` 與全域 `CLAUDE.md` 已載入。

## 安裝行為

- 目的地預設為 `${CLAUDE_CONFIG_DIR:-$HOME/.claude}`。
- 若已有 `CLAUDE.md`、`settings.json` 或同名 Rule，會先備份到 `~/.claude/backups/portable-config-<timestamp>/`。
- `settings.json` 採遞迴合併，保留模板未涉及的既有設定。
- `CLAUDE.md` 會依參數產生；若已存在，必須加上 `--force` 才會取代，且仍會先備份。
- Plugin 使用 Claude Code CLI 重新安裝或更新，不提交第三方 Cache。

若要覆蓋既有 `CLAUDE.md`：

```bash
./install.sh \
  --git-name "<YOUR_GIT_AUTHOR_NAME>" \
  --github-user "<YOUR_GITHUB_USERNAME>" \
  --force
```

## 安全注意事項

在 Fork、修改或公開前，請再次執行：

```bash
./scripts/audit-public.sh
git diff --cached
```

掃描只能降低意外洩漏風險，不能證明 Repository 不含敏感資料。不要把完整 `~/.claude`、`~/.claude.json`、`skills/synced` 或 Plugin Cache 加入版本控制。

## License

[MIT](LICENSE)
