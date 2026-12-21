# LiangHao 專案設計原則與回歸檢核

開發時先找一個做過同類工作的專案，確認它解決的問題、保留的操作與曾出錯的條件；再從下表挑出這次會碰到的項目寫進計畫或交接文件（小修訂只需核對被改到的流程）。

## 產品設計原則

1. **首屏讓人開始工作。** 手機先呈現當下選擇與結果，細節按需展開；桌面把需比對的內容放同一工作區；暖紙手帳適合日常工具，2D 文具工坊適合桌面工作台，操作名稱維持白話。[個人偏好](preferences.md) · [每日冰飲](https://github.com/lianghao02/Daily-Drink-Calculator/blob/main/README.md)
2. **自動化重複步驟，讓使用者確認關鍵結果。** 照片先預覽版面再匯出；精油先填用量再確認成本與濃度，低頻設定留在需要時找得到的位置。[照片清冊](https://github.com/lianghao02/Photo-Report-Generator#readme) · [AromaCraft 配置](https://github.com/lianghao02/AromaCraft-Studio/blob/main/docs/%E6%A1%8C%E6%A9%9F%E8%88%87%E6%89%8B%E6%A9%9F%E9%85%8D%E7%BD%AE.md)
3. **保住來源，讓結果可核對。** 檔案工具保留原檔與來源關係；缺值、衝突或範圍不完整須顯示狀態與依據，零筆、失敗與尚未查詢分開呈現。[Takeout Organizer](https://github.com/lianghao02/14_Google-Photos-Takeout-Organizer/blob/main/README.md) · [ChainFlow](https://github.com/lianghao02/chainflow-inspector/blob/main/README.md)
4. **用現場會拿到的版本驗收。** 開發前確認實際場景（網址、手機主畫面、雙擊 HTML、Windows 免安裝包），據以決定技術與驗收入口。[標竿藍圖](project-blueprints.md) · [發布把關](../../lianghao-development/references/release-and-changelog.md)

## 按改動類型找驗收項目

| 這次改到 | 曾踩過的問題或已採用的防線 | 這次怎麼驗 |
|:---|:---|:---|
| **手機導覽、桌面工作台、拖曳與快捷鍵** | 照片清冊改事件委派後拖曳套到整個容器無法換位；AromaCraft 跑 DOM 替身後仍做手機與桌機目視驗收。[照片清冊](https://github.com/lianghao02/Photo-Report-Generator/blob/main/CHANGELOG.md) | 從實際入口走一次主流程；改拖曳實測拖放核對順序，改手機版測開啟鍵盤、切頁再返回確認未存內容。 |
| **CSV、Excel、照片與進度檔匯入** | 金融資料解析曾遇第二檔金額清洗不一致及同名衝突；照片清冊修過合併進度漏欄位並保留舊工作檔入口。[金融解析](https://github.com/lianghao02/Financial-Data-Parser/blob/main/CHANGELOG.md) | 用兩份輸入、同名異內容、前導零、多工作表與舊格式樣本，匯入匯出重開核對筆數、型別與檔名。 |
| **批次處理、匯出、取消與復原** | 警用影像工具曾在截圖存檔時切換影片錯置來源，取消轉檔也曾漏寫索引；Takeout Organizer 以複製＋雜湊護原檔。[警用影像](https://github.com/lianghao02/Police-Image-Toolkit/blob/main/docs/REVISION_REVIEW.md) | 處理到一半取消或切換來源再重試，核對輸出與索引歸屬；涉回收／覆寫時補測撞名、還原與原檔雜湊。 |
| **查詢、分析與 AI 輔助** | ChainFlow 分開零筆／失敗／未採集；車行軌跡手帳標示共現與路線判讀限制。[車行軌跡手帳](https://github.com/lianghao02/LPR-Track-Analyzer/blob/main/README.md) | 用合成資料測正常、零結果與缺漏／逾時，核對畫面與匯出保留來源、範圍、限制與錯誤。 |
| **同步、備份與資料遷移** | 家庭行事曆曾把雲端寫入失敗後的本機儲存顯示為成功；現有遷移皆備份、預覽、支援重試並由目的端讀回核對。[反模式](anti-patterns.md) · [家庭行事曆](https://github.com/lianghao02/Calendar-Card-App/blob/main/FIREBASE_SETUP.md) | 模擬斷線、權限拒絕或部分成功，核對狀態與草稿；同備份重試查重複與衝突並讀回；改權限另用他帳號驗隔離。 |
| **離線 HTML、PWA、快取與前端相依** | 金融解析曾因 CDN 斷網破版；同來源多 PWA 曾互刪快取。[Web 解法庫](solutions-web-and-office.md) | 承諾雙擊直開就用正式打包檔從 `file://` 測；承諾 PWA 離線就測連線、斷網重開、升版，並確認同來源另一 App 仍離線可用。 |
| **Windows 打包、更新與作品集版本** | PaperSwitch 曾遇防毒短鎖卻仍升版號；Project Hub 須分開核對線上版、正式 Release 與候選版。[桌面解法庫](solutions-desktop-python-game.md) | 用實際發布包從含中文與空白路徑啟動；改更新程式就測鎖檔、重試與還原；分別記下驗證過的網址與版本。 |
| **遊戲存檔、關卡進度與操作回饋** | 武俠打字傳修過續玩零失誤誤判、特訓覆蓋主線與錯題重複計數。[武俠打字傳](https://github.com/lianghao02/16_Wuxia-Typing-Legend/blob/master/README.md) | 開舊存檔、從主線進特訓再返回、重跑連錯與續玩，核對提示、錯題計數與存檔內容。 |

## 每次修訂的三個檢查點

- [ ] **動手前**：記下正常入口、相近專案、要保留的舊行為與一個相關失敗情境；修 Bug 先重現。
- [ ] **實作後**：從正常入口重跑主流程與失敗情境；涉舊資料、取消、重試或切來源時用樣本核對。
- [ ] **交付時**：記錄驗證版本、環境與結果，標明待實機驗收項；具跨專案防雷價值者補回 Playbook。

```text
本次改動／驗收入口：
參考專案與既有行為：
相關歷史問題／觸發條件：
本次保留的資料或操作：
正常流程的預期結果：
失敗／取消／重試的預期結果：
已驗證的版本、環境與證據：
待驗證：
```

延伸閱讀：[Playbook 首頁](../SKILL.md) · [歷史踩雷禁區](anti-patterns.md) · [Web 與公務解法](solutions-web-and-office.md) · [桌面／Python／遊戲解法](solutions-desktop-python-game.md) · [發布把關](../../lianghao-development/references/release-and-changelog.md)
