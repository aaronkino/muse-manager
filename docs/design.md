# 介面設計規範 v0.1

以 [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/) 為設計依據，參照 Apple 官方 [Adopting Liquid Glass](https://developer.apple.com/documentation/TechnologyOverviews/adopting-liquid-glass)；非 Apple 認證或逐字轉載。

## 核心 UX
- 工作內容就是 Muse 官方網頁，控制介面退居次要層級。
- 開啟 → 選帳號 → 操作，最多兩步；不另造聊天介面。
- 名稱與識別色只輔助辨識；選取狀態必須有文字／指示，不以顏色單獨表示。
- Windows：[Split views](https://developer.apple.com/design/human-interface-guidelines/split-views) 與 [Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars)：左 252px 清單、右內容；上方工具列提供返回、前進、重新整理與當前帳號識別。
- iPhone：原生 NavigationStack、帳號列表及工作區；返回列表保留 WebView；頂部顯示帳號名稱，底部原生工具列，遵循安全區。
- 新增／重新命名使用簡短表單；不要求帳密。移除名稱需確認，保留資料避免意外損失。
- 系統字型；iOS 採 SwiftUI 文字樣式與 Dynamic Type；Windows 採 Segoe UI／系統字型，允許縮放。觸控操作至少 44pt 高。
- 深淺模式跟隨系統；圖示與背景有足夠對比，焦點清楚；減少動畫、避免過度透明與自製玻璃效果。
- 錯誤揭示實際原因，不偽造在線、登入狀態、剩餘額度；官方頁面若要求驗證，交由使用者正常完成。
- [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)、[Layout](https://developer.apple.com/design/human-interface-guidelines/layout)、[Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)。

## 驗收
1. A／B 帳號各自進入官方頁面、分開登入。
2. A/B 切換不串帳，官方功能可用；重啟 App 後回到先前帳號。
3. 不能取得其他帳號登入狀態；不把 Cookie/Token 放到 Git。
4. 兩台裝置各自獨立保存，不共享登入；觀察 21 天正常使用是否失效，不做背景自動續期或規避驗證。
5. 以鍵盤及螢幕閱讀器實測新增、切換、重新命名、返回、刷新。iPhone 測小尺寸與大字；Windows 測深淺色與縮放。
