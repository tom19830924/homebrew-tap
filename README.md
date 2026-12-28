# homebrew-tap

個人 Homebrew Tap（`tom19830924/tap`），收錄個人工具的 Formula／Cask，並由各專案的 GitHub Actions Release workflow 在發佈版本 tag 後自動更新。

## 使用方式

```bash
brew tap tom19830924/tap
brew install tom19830924/tap/<formula>
```

## 維護 `TAP_WRITER`

推送至此倉庫的專案清單維護在 [repos.txt](repos.txt)，共用 Actions Secret `TAP_WRITER`（僅需授權本倉庫 `Contents: Read and write` 的 Fine-grained PAT）：

```bash
# 檢查各專案 Secret 狀態
./rotate-tap-writer.sh --check

# 一次更新清單內所有專案的 TAP_WRITER
./rotate-tap-writer.sh
```
