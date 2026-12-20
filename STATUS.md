# 報名表產生器（Notion 版）目前進度

最後核對：2026-12-08。此檔依 `D:/temples/玄門/_AI共用架構紀錄.md` 〇之五，是本專案的單一現況入口；專案 `CLAUDE.md` 開頭的舊版號／舊進度只是歷史紀錄，衝突時以本檔為準。

## 2026-12-19 範本層新增：分享 QR 頁 ＋ 後台報名控制（本機自驗完成、未部署、未套任何線上表）

- **做什麼**：在產生器範本引擎層加兩個「以後新產生的報名表都自帶」的固定功能。只動範本（`tmpl_*.html`）與產生器組裝／路由（`Code.gs`），**沒有重新產生或 redeploy 任何線上已部署的舊表、沒碰任何活動資料夾、沒部署產生器本體**。線上 @16 現況不變。
- **功能 A — 分享 QR 頁（`?page=qr`）**：新增 `tmpl_qr.html`，內嵌 qrcodejs 1.0.0（MIT）在瀏覽器離線繪製 QR，**QR 內容＝本表自身 `WEB_APP_URL`**（用既有注入值，不打任何外部 QR 服務）。`tmpl_Config.html` 加 `getClientConfig('qr')` 分支（只給標題與自身網址，不含密碼）。`tmpl_report.html` 加「🔗 分享 QR」連結開 `?page=qr`。`Code.gs` 的 `buildFiles_` 用 `tpl_()`（非 rawTpl_）註冊 `qr.html`＋`qrInject`。
  - 🔴 外部 QR 服務零引用：測試斷言擋 `api.qrserver.com|chart.googleapis.com|quickchart.io|goqr.me`，另 grep 產出 `tmpl_qr.html` 回 0 筆。
- **功能 B — 後台「報名控制」區塊**：把「緊急關閉／報名開始時間／報名結束時間」從 `Config.gs` 常數改成後端可改，存 Script Property 覆蓋值（`REG_CLOSED_OVERRIDE`／`REG_START_OVERRIDE`／`REG_END_OVERRIDE`）。
  - `tmpl_Code.html` 新增 `regOverrides_()`：**讀 Script Property 覆蓋優先、讀不到回退 `Config.gs` 預設**（有 `typeof PropertiesService` 防呆＋try/catch）；`registrationState_` 改用覆蓋值，**優先序不變**（緊急關閉 > upcoming > closed > open，`invalid_schedule` 保留）。新增 `regControlLoadApi(password)`／`regControlSaveApi(password, settings)`，**沿用既有 `CONFIG.REPORT_PASSWORD` 密碼機制**，存檔前驗格式（`registrationTimeMs_`）與「結束晚於開始」，回傳即時 `registrationState_()`。改完**即時生效、不必 redeploy**。
  - `tmpl_report.html` 加「⚙ 報名控制」密碼門分頁（緊急關閉 checkbox＋兩個 `datetime-local`，font-size:16px 防 iOS 縮放），接 `regControlLoadApi(AUTH)`／`regControlSaveApi(AUTH,…)`。
  - 時區沿用 `registrationTimeMs_`（UTC+8 台北），未另寫時間邏輯。
- **驗證證據**：
  - `node tests/notion-template-safety.tests.cjs`：本輪新增／改動的斷言（第 268–1025 行：Script Property 覆蓋優先序、`regControlLoadApi`/`SaveApi` 密碼與格式驗證、產出 `qr.html` 內嵌 QRCode／注入 `getClientConfig('qr')`／無外部 QR／無密碼、`report.html` 帶分享 QR＋報名控制串接）全部通過（Node assert 遇錯即停，停在第 1040 行＝我的斷言之後）。
  - 畫面：`screenshots/qr-desktop-1280.png`、`screenshots/qr-mobile-390.png`（QR 正確繪出、網址顯示在下方）、`screenshots/report-regctl-1280.png`（報名控制分頁＋分享 QR 鈕＋緊急關閉＋兩個時間欄）。
- **gas-test（靜態審查）**：無 🔴／🟡。`PropertiesService.getScriptProperties().getProperty/setProperty` 用法正確；密碼門沿用既有模式；**功能 A／B 皆未新增 UrlFetchApp 或任何 OAuth scope**（QR 純前端繪製、報名控制用既有 `PropertiesService`）→ 不產生「新增 scope 要先授權再 redeploy」的缺口。內嵌庫放在 `<script>` 內、經 `tpl_()`（RAWTEXT 安全，無 `</script` 片段）。`PITFALLS.md`〔2026-10-12 Script Property〕已守住：覆蓋值缺省即回退 Config（不會出現「服務尚未設定」），且屬本表自身設定值非密鑰，不需模擬器 DPAPI。**坑：無新增**。
- 🔴 **卡點／未驗**：
  - `tests/notion-template-safety.tests.cjs` 在第 1040 行既有斷言失敗（期望舊 `clasp deploy -i $deployId`，但部署模板 `tmpl_auto_deploy_ps1.html` 已改用 `clasp redeploy … --versionNumber`／`clasp deploy -d`）。**此失敗為既有、與本次改動無關**（prior session 以 `git stash` 我的改動後跑 committed 版本結果相同），屬部署敏感區，未代為修改，交 主 session／使用者決定。
  - `tests/generator-local-smoke.tests.cjs`（需本機模擬器 port 3100）與「產一包真 zip 端到端跑 `?page=qr`＋後台改報名控制」本輪未跑。
  - ⚠️ 文件不一致待 主 session 釐清：`玄門\CLAUDE.md` 記本產生器「已封存、別用」，但本 STATUS 與 PUBLIC repo 顯示持續開發、線上 @16 在用。本輪依 主 session 指示在此範本層施作；封存註記的去留請 主 session 與使用者對齊。
- **未部署、未套任何線上表**：要套到哪張線上表、是否 redeploy 產生器本體，依既有限制由 主 session／使用者另行決定。

## 2026-12-08 待 Claude 處理：一般使用者免填 Notion 連線

- **需求與痛點**：有人反映自行取得 Notion API Token、找活動總資料庫 ID、分享 Integration 過於複雜。使用者決定把這個方向交給 Claude 處理；本段只記交接需求，**尚未實作、測試或部署**。
- **目標體驗**：一般使用者只填活動名稱、日期、品項、價格等活動內容，不需取得或輸入 Notion Token／資料庫 ID，也不需接觸 n8n。現有下載 ZIP 的自架流程保留為進階模式。
- **既有決策依據**：`D:/temples/玄門/_AI共用架構紀錄.md`「二、宮廟共用／代管模式」已規劃由管理方提供 Notion、n8n 與維護；中央登錄表記錄客戶／活動與 DB 對應，公開請求不得自行指定 DB ID。該模式目前只是架構方向，尚未取代本產生器。
- **建議實作方向，供 Claude 評估**：管理者先設定可用的 Notion Integration、目標位置與客戶／活動身分；產生器把活動設定交給 n8n，n8n 用伺服端憑證建商品檔、訂單主檔、交易明細，保存活動識別碼與三個 DB ID 的對應。一般使用者只拿活動網址及管理後台。
- **重要範圍**：目前 `Code.gs` 的 `createDbApi`／`generateApi` 與產出模板 `tmpl_Code.html`／`tmpl_Secrets.html` 仍依賴 Token 和 DB ID，產出的 GAS 直接打 Notion。若要一般使用者全程免填連線，不能只把建表改走 n8n；送單、查詢／修改、取消、名額、報表、商品管理等讀寫也須改走經授權的 n8n 路由，或提出等效且不把管理憑證交給使用者的方案。公開請求只傳活動識別碼，伺服端查授權對應並驗證表單與後台權限。
- **權限邊界**：若資料由管理方代管，可預先設定其 Notion 連線；若客戶堅持資料放在自己的 Notion 工作區，該工作區擁有者仍須完成一次授權／分享。不可把現有高權限 Notion Token 寫入公開頁面、下載 ZIP 或公開 webhook 回應。
- **接手順序**：先依現行 `SPEC.md`、`STATUS.md` 與程式確認 @16 的實際行為，完成代管模式的 SPEC／驗收案例，再實作與本機測試；正式部署另回讀部署版本與端到端驗證。現行 @16 的三層 Notion 送單、取消、改價仍未實打驗證，不得把本規劃當成已上線功能。

## 2026-12-06 可攜式部署包修正與正式部署

- 修正 `tmpl_auto_deploy_bootstrap.html` 與離線測試檔開頭誤寫成字面 `\\xef\\xbb\\xbf` 的問題；測試改為先把 HTML 模板複製成實際產物的 `.ps1` 再執行。
- `pwsh -NoProfile -File tests/deployment-bootstrap.tests.ps1` 已通過，涵蓋空白工具環境停下、既有工具、官方網址與 hash 檢查、下載失敗；`tests/deployment-profile.tests.ps1` 與 `notion-template-safety.tests.cjs` 也通過。坑：這次新發現模板開頭的字面 BOM 與 `.html` 不能直接當 `.ps1` 執行，已修於模板及測試。
- `tests/portable-package.tests.cjs` 已驗證 `buildFiles_` 會產出五個部署檔，產出的 bootstrap 含真正 UTF-8 BOM 且可由 Windows PowerShell 解析；`clasp status --json` 確認新模板列在 `filesToPush`。clasp 3.3.0 官方 npm 封裝另釘選本機核對的 SHA-256，下載後驗證才交給 npm 安裝。
- 已核對 `andesnice@gmail.com` 帳號及既有部署 ID，推送 19 個 GAS 檔案，建立版本 16，明確執行 `clasp redeploy ... --versionNumber 16`；`clasp list-deployments` 回讀正式網址指向 @16。部署腳本與產出模板改為「建立版本 → 明確重新部署 → 回讀版本」，避免之前只建立版本而網址仍在舊版。
- 尚未以正式產生器實際下載 zip，也未在未預裝工具的全新 Windows x64 電腦測過自動下載與首次部署；不得把本機離線測試視為正式包驗收。

## 2026-12-04 驗收續行

- 正式 @14 的 Notion「一鍵檢查連線」於 2026-12-04 實際畫面回 `UrlFetchApp.fetch` 缺 `script.external_request` 權限；尚未打到 Notion，不能判斷 token／DB ID 有問題。`Code.gs:542` 的 `authorizeApp()` 已呼叫 `ScriptApp.requireAllScopes(FULL)`；需部署擁有者在產生器 GAS 編輯器手動執行並允許外部連線，再回正式頁重試。`clasp login` 只授權 CLI，不能代替此步。錄影流程暫停在這個授權卡點。
- **正式部署已回讀確認為 @14**：`clasp list-deployments` 顯示既有部署 ID `AKfycbx9UMfie4J0KNXudOD0yyEjmdkVT8c7T1MsYs0D--EVc0mjW2sP9P3ZzaApy11cPhmK2Q @14`。第一次一鍵部署後僅建立版本 14、正式部署仍指 @13；已明確執行 `clasp redeploy ... --versionNumber 14` 並回讀修正。
- 操作影片製作中：已錄活動設定段落於 `screenshots/operation-video/01-generator-settings.mp4`；實際建 DB、下載 zip 與部署段落等待使用者在自己的 Chrome 頁輸入 Notion Integration Token 和活動總資料庫 ID，並下載測試 zip。未錄到或部署的部分不算完成。
- 使用者表示已透過模擬器驗證可用，並提供 Notion 活動頁含商品檔、訂單主檔、交易明細三張資料庫的截圖；此證據可確認建表畫面，尚不能替代本輪對正式 `/exec` 的實際 submit／取消／改價回讀。
- 靜態驗收找到並修正：商品全停用時誤回舊品項快照；取消明細失敗卻回成功及重試無法補取消；新增商品查詢失敗仍寫入；更新商品未核對所屬資料庫及同名。前台與查詢頁已接受空商品清單。修正位於 `tmpl_Code.html`、`tmpl_index.html`、`tmpl_lookup.html`，回歸測試在 `tests/notion-template-safety.tests.cjs`。
- 產出 zip 的 `tmpl_auto_deploy_menu.html` 原先缺 clasp 只提示手動安裝；現改為偵測 Node.js／npm，存在時詢問使用者是否安裝 clasp 3.3.0，缺 Node.js 時顯示安裝網址。未在無人確認下自動安裝，也未測過全新 Windows 電腦。
- 本機驗證：`node tests/notion-template-safety.tests.cjs`、`pwsh -NoProfile -File tests/deployment-profile.tests.ps1` 均 OK；`git diff --check` 無錯。
- 已解除的部署卡點：`clasp list-deployments` 曾回 `invalid_grant`／`invalid_rapt`；使用者重新登入後，已核對 `andesnice@gmail.com`、push GAS、建立 @14 並重新部署成功。

## 目前狀態：正式部署 @16（三層資料模型及可攜式部署包；尚未實打 Notion 驗證）

- **線上現況**：對外正式部署於 2026-12-06 已 redeploy 至 @16，網址不變（`AKfycbx9…/exec`）。部署版本以本檔開頭的當輪 `clasp list-deployments` 回讀為準；先前 @13、@14 為歷史。clasp 登入擁有者為 `andesnice@gmail.com`。
- 🔴 **仍未實打 Notion 端到端驗證**：@13 是「測試綠＋靜態審查」就上線的，沒有真的用它產一張三層表、建三層 DB、跑 submit／取消／後台改品項。上線≠已驗；依賴前請先產一張測試表驗過。
- 🌐 **2026-11-26 此 repo 已轉 PUBLIC**（使用者拍板，覆蓋 2026-08-15「全部 private 不轉 public」的舊決定；僅此一個 repo 例外）。公開前已掃過工作目錄＋全部歷史無 Notion/Google 金鑰；真 token 在 Script Properties 不在 repo。repo 內含使用者 Email 與回報用 DB ID（`3a48db83…`／`d7a8da3c…`），使用者同意公開。🔴 **之後任何 commit 進此 repo 前，務必再掃一次不要混進活的憑證**。
- **本輪完成的是「產生器本體改成一律產出三層資料模型」**：訂單主檔 ← 交易明細 → 商品檔（項目設定檔）。即使最單純的活動也走三層；只產新表，**沒有舊表遷移工具**。
- 三層定義：
  - **訂單主檔**（runtime `notionOrderDbId_()`）：一列＝一筆報名，`總金額` 是唯一財務真值，**沒有每品項的 Number 欄**。
  - **交易明細**（`notionDetailDbId_()`）：一列＝一張訂單裡的一個品項；relation 訂單／商品（single_property）＋品項名稱／計價模式／單價快照／數量／小計／狀態 快照。
  - **商品檔**（`notionItemDbId_()`）：一列＝一個可選品項；廟方在這裡加品項／停用品項，**不必重新產出報名表**（報名表即時讀 `啟用=true` 的列）。
  - 取消＝把 `報名狀態`／明細 `狀態` 設為 `已取消`，**永不刪列**。
- Notion token 與三個 DB ID 只放產出的 `Secrets.gs`（`notionToken_`／`notionOrderDbId_`／`notionDetailDbId_`／`notionItemDbId_`），**絕不注入任何前端頁面**。

## 已完成與已驗證（本機層級）

- **2026-11-26 新增「商品管理」後台功能（本機改完、測試綠、未 push／未 redeploy／未實打 Notion）**：
  - 需求：宮廟同工不必開 Notion，直接在後台網頁改價格／加品項／上下架。**三個資料庫架構不變、商品檔 10 個欄位不變，純 GAS 新增**（符合使用者「不修改資料庫架構，只修改 GAS」）。只適用於已是三層（有商品檔）的活動。
  - `tmpl_Code.html`（產出的 Code.gs）新增三支密碼門 API：`itemManageLoadApi`（讀商品檔全部品項，含停用，不走只回啟用的 `effectiveItems_`）、`itemCreateApi`（新增一列，品項名稱必填且擋同名）、`itemUpdateApi`（PATCH，只改有帶的欄位，上下架＝只帶 enabled）＋共用 `buildItemProperties_`。全部以 `CONFIG.REPORT_PASSWORD` 驗證、不回傳 token。
  - `tmpl_report.html`（產出的 report.html）新增「🏷 商品管理」分頁：可編輯表格（品項名稱／計價模式／單價／最低金額／單位／數量上限／排序/場次/啟用）＋每列「💾 儲存」＋「➕ 新增品項」；存檔後報名表即時讀到新價（報名表每次載入走 `itemsLoadApi`→商品檔，不必重新產出／部署）。
  - `SPEC.md`：補「商品管理（後台，密碼門）」介面契約段與第 7 條驗收。
  - gas-test：**靜態審查**（未實跑 `/exec`、未實打 Notion），無 🔴；`notionApi_` 已含 Bearer＋Notion-Version＋muteHttpExceptions，單筆寫入無批次迴圈故不需 sleep。
  - 測試：`node tests/notion-template-safety.tests.cjs` → `OK`。
  - 🔴 未驗：沒實際對三層 DB 跑過一次「後台改價→報名表讀到新價」；要等建好三層 DB＋clasp login 後才能端到端驗。
- **2026-11-26 兩個前端修正（本機改完、測試綠、未 push／未 redeploy）**：
  - 🐛 **送出前確認遮罩「- 未填院別」bug**：沒有「所屬單位」欄的活動，按送出後名字後面會多一個「- 未填院別」。根因在 `tmpl_index.html` 確認遮罩那一行——`CFG.GROUP_FIELD` 為 null 時 fallback 到字面字串 `'未填院別'`。改成有選才顯示院別、沒欄位就不加後綴（純畫面顯示，Notion 訂單主檔 title 本來就是乾淨 `entry.name`，資料未受影響）。
  - 🏷️ **去宮廟化文字**：產品已不限宮廟（可用在團購／活動報名／宮廟祈福）。把 `ui.html`、`tmpl_index.html` 裡「預設宮廟封面」「晨光山巒中的宮廟」等字樣改成中性（「預設封面」「活動封面主視覺」）。`宮廟祈福`保留為其中一個情境 preset；**預設封面圖經使用者 2026-11-26 拍板「圖不改」，維持現狀**。
  - 測試：`node tests/notion-template-safety.tests.cjs` → `OK`。這兩處是前端模板（HTML/JS 顯示＋文字），未動 GAS 伺服器端 Notion/UrlFetchApp 邏輯，gas-test 審查範圍不適用。
- **產生器 `Code.gs`**：`createThreeTierDbs_`（建 商品檔→訂單主檔→交易明細＋`seedItems_` 灌初始品項）、`buildItemDbProps_`／`buildOrderDbProps_`／`buildDetailDbProps_`（明細 relation 用 `single_property`）、`normalizeCfg_`／`validateCfg_` 收三個 DB ID（各驗 32 碼 hex）、`createDbCore_` 回傳 `{orderDbId, detailDbId, itemDbId}`。`SCHEMA_VERSION=4`、`REG_STATUS=['有效','已取消']`。
- **產出 runtime `tmpl_Code.html`**：`submitApi`（主檔先寫好總金額再逐品項寫明細）、`publicCancelApi`（先取消主檔、連帶取消其明細）、`capacityLoadApi`／名額檢查（讀有效明細數量）、`reportUpdateApi`＋`rebuildOrderDetails_`（品項異動重寫明細並回寫總金額）、`effectiveItems_`（即時讀商品檔、查不到退回 CONFIG 快照）。
- **`SPEC.md`**：已改寫為三層資料模型與介面契約。
- **測試（本機 vm／PowerShell，非實打 Notion）**：
  - `node tests/notion-template-safety.tests.cjs` → `OK`（整份已從單一 DB 改寫成三層契約：submit 寫 lock→query→order-write→detail-write→release、取消連帶取消明細、名額讀有效明細、產生器建三個 DB＋seed）。
  - `pwsh -NoProfile -File tests/deployment-profile.tests.ps1` → `OK`。
- **gas-test 靜態審查**（未實跑 `/exec`、未實打 Notion）：無 🔴；一個 🟡 ＝家庭模式 `匯款金額` 寫進每一列，與玄門「多筆展開型只記第一列」慣例不符（屬既有行為，非三層新引入）；其餘 🔵 見回報。

## 尚未驗證與卡點

- ~~clasp 登入失效~~ → 2026-11-26 已 `clasp login` 重新授權、已 redeploy @13。
- **整個三層改版都還沒實打 Notion 驗證**：沒有實際建過三層 DB、沒跑過一次真的 submit／取消／後台改品項。目前證據只到「本機 vm 測試全綠」，**@13 雖已上線但不等於線上會過**。
- `node tests/generator-local-smoke.tests.cjs` 本輪**未跑**：需要本機 GAS 模擬器在 port 3100，環境沒起這台（`fetch failed`）。
- 這一版尚未經 Codex 依 `SPEC.md` 驗收（本案採「Claude 寫、Codex 驗」）。

## 下一步（接手就從這裡開始）

1. 終端機 `clasp login` 重新授權（擁有者 `andesnice@gmail.com`）。
2. 交 Codex 依 `SPEC.md` 驗收三層改版（generator＋runtime）。
3. 建三層 Notion DB：先在法沿DB 建活動列，再建 商品檔／訂單主檔／交易明細；把三個 DB ID 回填產出專案的 `Secrets.gs`。
4. 本機模擬器端到端（起 port 3100）＋產一包真 zip，照中元四項驗收＋三層特有項（明細連帶取消、商品檔加列即生效、總金額＝明細小計總和）。測試資料姓名填「測試資料請刪」，測完刪列。
5. 🔴 對外 redeploy 既有部署 ID 前**先問使用者**；要不要處理 🟡 家庭 `匯款金額` 慣例，一併交 Codex。

## 人工收尾（AI 做不到）

- `clasp login`（擁有者本人授權）；對外 redeploy 核可；每支新產出專案由部署擁有者在 Apps Script 編輯器執行一次 `authorizeApp()`；Notion 把三個 DB 分享給 integration。

## 歷史紀錄（線上現況來源）

- **@12（意見回報外部連線授權檢查，2026-10-27）**＝目前對外線上版，單一 DB 模型＋頁內意見回饋彈窗（`submitFeedbackApi` 寫「宮廟客戶意見DB」`3a48db83bd93805eb572c02b1c9da2c2`）。匿名 GET 正式 `/exec` 回 200、頁面標題「通用活動報名表產生器」。提交 `dc7e381`，GitHub 分支 `agent/registration-safety-ui-workflow`。
- 更早：@11 雙欄版型＋宮廟封面；@10 新增建議填單彈窗；8/04–8/05 改版建新 clasp 專案（Script ID `16xE0nz3Kg0hwxlz4iQ4ulZx41mZCZ46e-noAaSW-icqqzn-QsB4ifSy_`、部署 `AKfycbx9UMfie4J0KNXudOD0yyEjmdkVT8c7T1MsYs0D--EVc0mjW2sP9P3ZzaApy11cPhmK2Q`）。舊 n8n 版 Script／部署已作廢。
