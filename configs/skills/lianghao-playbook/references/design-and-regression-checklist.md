# LiangHao 專案設計原則與回歸檢核

開發時先找一個做過同類工作的專案，確認它解決的問題、保留的操作與曾出錯的條件。再從下表挑出這次會碰到的項目，把驗收情境寫進當次計畫或交接文件。小修訂通常只需核對被改到的流程。

## 產品設計原則

1. **首屏讓人開始工作。** 手機先呈現當下的選擇與結果，需要細節時再展開。桌面把需要互相比對的內容放在同一個工作區。暖紙手帳適合日常工具，2D 文具工坊適合桌面工作台，操作名稱維持白話。[LiangHao 介面偏好](preferences.md) · [每日冰飲](https://github.com/lianghao02/Daily-Drink-Calculator/blob/main/README.md)
2. **自動化重複步驟，讓使用者確認關鍵結果。** 照片可批次排序、套版與輸出，使用者能先預覽版面再匯出。精油配方先填原料用量，再確認成本與濃度，低頻設定留在需要時可找到的位置。[照片清冊](https://github.com/lianghao02/Photo-Report-Generator#readme) · [AromaCraft 桌機與手機配置](https://github.com/lianghao02/AromaCraft-Studio/blob/main/docs/%E6%A1%8C%E6%A9%9F%E8%88%87%E6%89%8B%E6%A9%9F%E9%85%8D%E7%BD%AE.md)
3. **保住來源，讓結果可核對。** 檔案工具保留原始資料與來源關係。遇到缺值、衝突或分析範圍不完整，讓使用者看見狀態和依據。查詢零筆、查詢失敗和尚未查詢要各自顯示。[Takeout Organizer](https://github.com/lianghao02/14_Google-Photos-Takeout-Organizer/blob/main/README.md) · [ChainFlow](https://github.com/lianghao02/chainflow-inspector/blob/main/README.md)
4. **用現場會拿到的版本驗收。** 開發前先確認使用場景是網址、手機主畫面、雙擊 HTML、Windows 免安裝包或其他部署方式。環境限制會影響技術選擇及驗收入口。[跨專案標竿藍圖](project-blueprints.md) · [發版檢核](../../lianghao-development/checklists/release-gate.md)

## 按改動類型找驗收項目

| 這次改到 | 曾踩過的問題或已採用的防線 | 這次怎麼驗 |
| --- | --- | --- |
| **手機導覽、桌面工作台、拖曳與快捷鍵** | 照片清冊改用事件委派後，拖曳樣式套到整個縮圖容器，卡片無法換位。AromaCraft 的 DOM 替身驗證後仍列有手機與桌機目視驗收。 [照片清冊修訂紀錄](https://github.com/lianghao02/Photo-Report-Generator/blob/main/CHANGELOG.md) · [AromaCraft 版面驗收](https://github.com/lianghao02/AromaCraft-Studio/blob/main/docs/%E6%A1%8C%E6%A9%9F%E8%88%87%E6%89%8B%E6%A9%9F%E9%85%8D%E7%BD%AE.md) | 從實際入口操作一次主流程。改拖曳就用滑鼠拖放並核對順序，改手機版就開啟鍵盤、切頁再返回，核對輸入、儲存鍵與未存內容。 |
| **CSV、Excel、照片與既有進度檔匯入** | 金融資料解析曾遇第二個檔案的金額清洗不一致及同名輸出衝突。照片清冊修過合併進度時漏補欄位，並保留舊工作檔入口。 [金融資料解析修訂紀錄](https://github.com/lianghao02/Financial-Data-Parser/blob/main/CHANGELOG.md) · [照片清冊修訂紀錄](https://github.com/lianghao02/Photo-Report-Generator/blob/main/CHANGELOG.md) | 用兩個輸入檔、同名異內容、前導零、多工作表及相關舊格式做樣本。匯入、匯出後重開，核對筆數、欄位型別、合併結果及檔名。只選和改動有關的樣本。 |
| **批次處理、匯出、取消與復原** | 警用影像工具曾在截圖存檔期間切換影片時錯置來源，取消轉檔也曾漏寫已完成項目的索引。Takeout Organizer 以複製、人工核對及雜湊驗證保護來源。 [警用影像工具驗收](https://github.com/lianghao02/Police-Image-Toolkit/blob/main/docs/REVISION_REVIEW.md) · [Takeout Organizer](https://github.com/lianghao02/14_Google-Photos-Takeout-Organizer/blob/main/README.md) | 處理到一半取消或切換來源，再重試並核對輸出及索引歸屬。涉及回收或覆寫時，補測撞名、還原及原檔雜湊。 |
| **查詢、分析與 AI 輔助** | ChainFlow 把零筆、失敗和未採集分開。車行軌跡手帳標示共現與路線的判讀限制。 [ChainFlow](https://github.com/lianghao02/chainflow-inspector/blob/main/README.md) · [車行軌跡手帳](https://github.com/lianghao02/LPR-Track-Analyzer/blob/main/README.md) | 用合成資料測正常、零結果和資料缺漏或逾時。核對畫面及匯出是否保留來源、查詢範圍、限制與錯誤，涉及機敏資料時用合成或去識別樣本。 |
| **同步、備份、資料遷移** | 家庭行事曆曾把雲端寫入失敗後的本機儲存顯示為成功。現有遷移程序會備份、預覽、處理中斷重試並從目的端讀回核對。 [歷史踩雷紀錄](anti-patterns.md) · [家庭行事曆遷移與驗收](https://github.com/lianghao02/Calendar-Card-App/blob/main/FIREBASE_SETUP.md) | 模擬斷線、權限拒絕或部分成功，核對狀態提示與草稿。用同一份備份重試並檢查重複紀錄、版本衝突和已修改的資料，再由目的端讀回。改權限時另外用不同帳號驗證隔離。 |
| **離線 HTML、PWA、快取與前端相依** | 金融資料解析曾因 CDN 斷網破版。多個 PWA 放在同一 GitHub Pages 來源時，清除舊快取曾影響其他專案。 [金融資料解析修訂紀錄](https://github.com/lianghao02/Financial-Data-Parser/blob/main/CHANGELOG.md) · [跨專案離線解法](problem-solutions.md) | 承諾雙擊直開的版本就從實際打包檔用 `file://` 測。承諾 PWA 離線的版本就測連線開啟、斷網重開及版本更新，並確認同來源的另一個 App 仍可離線使用。 |
| **Windows 打包、更新與作品集版本** | PaperSwitch 曾在檔案遭防毒短暫鎖住時仍更新版號。Project Hub 要分別核對線上版、正式 Release 與開發中的候選版本。 [PaperSwitch 修訂紀錄](https://github.com/lianghao02/PaperSwitch/blob/main/CHANGELOG.md) · [Project Hub 版本核對](https://github.com/lianghao02/Project-Hub/blob/main/README.md) | 用實際發布包從含中文或空白的路徑啟動。改更新程式就測鎖檔、失敗重試與回滾。分別記錄驗證過的網址、版本或下載檔。 |
| **遊戲存檔、關卡進度與操作回饋** | 武俠打字傳曾修正續玩時零失誤誤判、特訓覆蓋主線及錯題重複計數。 [武俠打字傳版本紀錄](https://github.com/lianghao02/16_Wuxia-Typing-Legend/blob/master/README.md) | 開啟舊存檔，從主線進特訓再返回，重跑快速連錯與續玩。核對畫面提示、錯題計數及存檔內容。 |

## 每次修訂的三個檢查點

- [ ] **動手前**　記下正常入口、相近專案、要保留的舊行為，以及一個與改動相關的失敗情境。修 Bug 時先重現，並記錄實際與預期結果。
- [ ] **實作後**　從正常入口重跑主流程和失敗情境。牽涉舊資料、取消、重試或切換來源時，用對應樣本核對資料與介面狀態。
- [ ] **交付時**　記錄驗證的版本、環境及結果，標出仍待實機或正式部署驗收的項目。若某個問題值得跨專案防止重演，更新既有 Playbook 對應條目，附上重現條件及驗收方法。

### 可直接貼進任務或交接文件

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

詳細架構選型查跨專案藍圖，技術修法查問題解法庫，新增歷史案例記在現有踩雷清單，發版沿用原有檢核。[個人實戰開發手冊](../SKILL.md) · [歷史踩雷清單](anti-patterns.md) · [問題解法庫](problem-solutions.md) · [發版檢核](../../lianghao-development/checklists/release-gate.md)
