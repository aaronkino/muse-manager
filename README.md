# Muse Manager

本機優先、獨立登入的 Muse 多帳號管理工具。未與 Meta 或 Muse 官方合作。

## 功能
- Windows：左側管理帳號，右側直接使用 https://muse.ai 的官方頁面。每個帳號使用 Electron 獨立、持久的 session partition。
- iPhone：SwiftUI 帳號列表與原生 WebKit 工作區，每個帳號使用獨立的 WKWebsiteDataStore。
- 兩台裝置各自登入一次；不匯入、擷取、同步或上傳 Cookie、Token、密碼，不使用 Muse 非官方 API。
- 帳號名稱與識別碼僅儲存在本機；不代表已驗證登入。登入是否有效由 Muse 官方頁面決定。
- 保留帳號瀏覽器分頁工作區，帳號可隨時切換；移除名稱會保留該帳號原有瀏覽資料，不會自動登出或刪除。
- 不繞過網站登入、驗證或安全措施。若 Muse 或第三方登入不支援內嵌瀏覽器，請使用官方瀏覽器的獨立設定檔／網頁 App。

## Windows（開發版）
安裝 Node.js LTS，於 `windows`：
```powershell
npm ci
npm start
```
`npm run dist` 建立 Windows 安裝檔（未簽署，可能出現 Windows 安全警告）。`npm test` 在獨立測試資料夾驗證持久 Cookie 隔離，不連線 Muse。

## iPhone（原始碼）
需 iOS 17 以上，以及 Mac 上 Xcode 和 XcodeGen；需使用自己的 Apple 開發簽署安裝，GitHub Pages 無法直接安裝此 App。
```sh
cd ios
xcodegen generate
open MuseManager.xcodeproj
```
在 Xcode 選取自己的簽署 Team、連接 iPhone，Run。正式 TestFlight / App Store 發布需要 Apple 帳號與相應審核。初始版本需在真機驗證 Muse 登入、切換及重啟後仍保留登入；未驗證前不宣稱相容或登入壽命。

## 介面設計
見 [設計規範](docs/design.md)。不模仿商標、不重新製作 Muse UI，只管理切換外殼。
