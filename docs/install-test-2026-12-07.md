# kitverse 安裝與啟用測試報告

- 日期：2026-12-07
- 對象：jiewenTsai/kitverse，commit cb3cfc9，KIT release kit-2026.12.07.4（kitverse 1.0.3、kits 1.0.1、kitsUI 1.0.2、kitJoin 1.0.1、kitDesign 0.11.0）
- 這份是安裝路線的實測紀錄，給之後改安裝程式或準備工作坊時參考。數字都來自實際輸出。

## 結論

README 和 kitsUI 手冊列出的 7 種安裝方式，在這台 Windows 和 WSL Ubuntu 都裝得起來。kitverse_check 每一項都是 ✔。kitsUI 用示範資料從 ① 資料走到 ④ 受試者評分，Windows 和 WSL 算出的結果一樣。

沒有發現會讓安裝失敗的問題。有三個值得改的地方（F1 到 F3），還有幾條路沒有測到（見「沒有測到的部分」）。

## 測試環境

| 項目 | Windows | WSL |
|---|---|---|
| 系統 | Windows 11 Home | Ubuntu 26.04 LTS（resolute），WSL2 |
| R | 4.5.3、4.6.0、4.6.2 都有。登錄檔的 Current Version 是 4.5.3 | rig 管理，current 是 4.5.3 |
| 其他 | 有 Rtools45 | sudo 要密碼。有 curl、wget。有 WSLg |

每個測試都裝進自己的空套件庫（先把環境變數 R_LIBS_USER 指到空資料夾，install.R 和 run_app.R 都會用它）。這樣比較像學員的新電腦，也不會動到原本套件庫裡的 kits 0.25.2。

## 安裝方式的結果

| 代號 | 方式 | 用的 R | 套件來源 | 有沒有編譯 | 時間 | 結果 |
|---|---|---|---|---|---|---|
| W1 | PowerShell 貼 irm install.ps1 \| iex | 4.5.3 | Posit binary + KIT release | 沒有 | 1.3 分 | 全 ✔，建三個捷徑 |
| W2 | 下載 KIT-install.bat 執行 | 4.5.3 | 同 W1 | 沒有 | 1.2 分 | 全 ✔，建三個捷徑 |
| W3 | 在 R 裡 source(install.R) | 4.6.2 | 同 W1 | 沒有 | 1.3 分 | 全 ✔，建三個捷徑 |
| W4 | 手動 install.packages 三行 | 4.6.2 | CRAN + r-universe | openssl、S7、lavaan | 1.7 分 | 全 ✔，不建捷徑 |
| W5 | kitsUI 的 ZIP，執行 run.bat | 4.5.3 | CRAN + KIT release | openssl、S7、lavaan | 約 2 分 | app 開起來 |
| W5b | 同 W5，但藏起 Rtools | 4.5.3 | 同 W5 | 沒有，改裝舊一點的 binary | 約 2 分 | app 開起來，校準正常 |
| U1 | WSL 貼 wget install.sh \| bash | 4.5.3 | Posit 的 26.04 binary + KIT release | 沒有 | 約 1 分 | 全 ✔，建三個捷徑 |
| U2 | WSL 在 R 裡 source(install.R) | 4.5.3 | 同 U1 | 沒有 | 約 1 分 | 全 ✔，建三個捷徑 |

KIT-install.bat 從 releases/latest 下載，內容和 repo 的 windows/install.bat 一樣（sha256 相同，CRLF 換行）。
時間是在這台電腦、網路順的情況。README 寫第一次 5 到 15 分鐘，學員的電腦可能比較慢。

## 啟用與操作

| 測試 | 結果 |
|---|---|
| Windows kitsUI（W3 的套件庫） | 示範資料 lan，全選波次。① 2 個量尺、97,102 列作答。② 2 個量尺都校準好了。③ lan M03 = 2.48 + 0.99 × lan M36。④ 分數 5,873 列 |
| WSL kitsUI，從 Windows 開 localhost | 開得到。四步結果和 Windows 一樣（同一條連結公式，5,873 列） |
| Windows kitJoin | 頁面正常，v1.0.1。沒有示範資料，上傳以後沒有測 |
| run.bat 開的 kitsUI（W5、W5b） | 頁面正常。W5b 跑到 ② 校準完成 |
| 「KIT 工具更新」捷徑的指令 | kitverse 已是最新版，更新 4 個 R 內附套件，重建捷徑，最後等 Enter。0.4 分 |
| kitverse_check 的 app 啟動檢查 | 所有測試都是 kitsUI、kitJoin 2 到 3 秒啟動 |

## 發現

### F1 Windows 的 install.ps1 不一定選最新的 R

這台有 4.5.3、4.6.0、4.6.2。install.ps1 先看登錄檔 HKLM\SOFTWARE\R-core\R，那裡的 Current Version 是 4.5.3，所以 W1、W2 都用 4.5.3，捷徑也指到 4.5.3。開始功能表的 R 通常是最新裝的 4.6.2，所以 W3 用 4.6.2。

結果是一個學員可能有兩份套件庫（win-library/4.5 和 4.6）。例如先在 R 裡跑 source()，之後又雙擊 bat。兩份都能用，所以不算錯，但助教排錯時會混淆。

run.bat 找 R 的順序又不一樣：PATH，登錄檔的 R64，登錄檔的 R，最後是資料夾，而資料夾是照修改日期排（dir /o-d），不是照版本排。

建議：install.ps1 在「夠新」的 R 裡選版本最高的，或者至少在畫面上說明為什麼選這一個。run.bat 和 install.ps1 用同一套找 R 的規則。

### F2 手動三行和 run.bat 用 CRAN，不是 Posit

install.R 在 Windows 會把 CRAN 換成 Posit Package Manager。README 摺起來的手動三行（W4）和 kitsUI、kitJoin 的 run_app.R（W5）用的是 cloud.r-project.org。這天 CRAN 的 Windows binary 比原始碼舊：openssl 2.6.0 對 3.0.0，S7 1.0.0 對 1.0.1，lavaan 0.7-3 對 0.7-4。

有 Rtools 的電腦會去編譯 openssl 和 S7。沒有 Rtools 的情況（W5b），run.bat 印「Binaries will be installed」，改裝舊一點的 binary，照樣能用。所以這不會讓安裝失敗。

還不確定的是互動的 R。學員在 R 視窗貼手動三行時，R 可能會問「Do you want to install from sources the packages which need compilation?」。這一段沒有驗證。

建議：run_app.R 和 README 的手動三行也用 Posit（和 install.R 一樣設 HTTPUserAgent），這樣三條路裝到的版本一致。README 寫「Windows and macOS need no Rtools」，對手動三行最好加一句說明。

### F3 WSL 裡開瀏覽器和桌面捷徑沒有把握

WSL 的 R 用 xdg-open 開瀏覽器。這台 WSL 沒有 wslview，xdg-settings 回 unknown desktop environment，沒有設預設瀏覽器。xdg-open 一個網址回 exit 0，但有沒有真的開出瀏覽器，這次沒看到。

.desktop 捷徑寫 Terminal=true，系統只有 x-terminal-emulator，沒有 gnome-terminal。從 WSLg 的開始功能表雙擊，能不能開出終端機和瀏覽器，沒有測。

不管這些，app 本身在 WSL 跑起來後，從 Windows 的瀏覽器開 http://127.0.0.1:埠號 是通的（WSL2 預設的 localhost 轉送）。

建議：README 的 Ubuntu 段落加一句 WSL 的用法：看終端機的「Listening on http://127.0.0.1:…」，把網址貼到 Windows 的瀏覽器。或者 kitverse 偵測到 WSL 時，把 browser 設成 wslview 或 explorer.exe。

## 沒有測到的部分

- 沒有 R 時安裝 R 的分支。Windows 要按 UAC，Ubuntu 要 sudo 密碼，這兩個 Claude 都不能代按或代輸入。只確認了 CRAN 的 apt 套件庫 resolute-cran40 存在（HTTP 200）。
- SmartScreen 的「Windows 已保護您的電腦」畫面。測試時的 bat 是用 PowerShell 下載的，沒有網路來源的標記。
- 真的用滑鼠雙擊 .lnk 和 .desktop 捷徑。這次是照捷徑裡的指令直接執行。
- kitJoin 上傳檔案以後的流程，kitsUI 的外部連結和任務二。
- 互動的 R 裡沒有 Rtools 的情況（F2）。
- 離線 USB 安裝、完全沒有 R 的 Windows。macOS 見下面的「Mac 實機測試」。

## Mac 實機測試

在一台 Mac 上照工作坊學員的方式走完整個流程：一行安裝、桌面捷徑更新、用 kitJoin 處理資料、用 kitsUI 建量尺。
由兩位模擬的大學生使用者（AI 代理）操作，一位只用 kitJoin，一位從 kitJoin 接到 kitsUI。
發現的問題分成高、中、低三級，高的和更新捷徑的問題當天修好並發布，其他的列在後面待修。

### 測試環境

- 測試時的版本：kitverse 1.0.1、kitsUI 1.0.1、kitJoin 1.0.1、kits 1.0.0、kitDesign 0.11.0（KIT release kit-2026.12.07.2）。
- Mac（Apple Silicon），CRAN 的 R 4.5.3。
- 獨立的使用者目錄和套件庫，不動到電腦原本的 R 套件。
- 安裝用 README 的一行指令；更新用桌面的「KIT 工具更新」捷徑；app 用桌面捷徑同樣的指令開。
- 資料：示範的 emo 資料，和一份模擬的 3 波 × 2000 人 × 200 欄的檔案（197 題，每題 1 到 5 分，缺答 9%，散在各題）。

### 分數（1 到 5）

| 部分 | 分數 |
|---|---|
| 安裝 | 5 |
| 更新 | 4（每次都重裝很多套件） |
| kitJoin：檔案上傳、遺漏值、橫向串接 | 5 |
| kitJoin：直向疊加、流失、篩選與摘要 | 4 |
| kitsUI：簡易模式 | 2 |
| kitsUI：測驗資訊、② 題目校準、④ 受試者評分 | 5 |
| kitsUI：① 資料 | 4 |
| kitsUI：使用手冊 | 3 |

### 高（已修）

1. **kitsUI 簡易模式，題目多時當掉。**
   - 197 題的檔案按「開始計算」，R 的記憶體漲到約 63 GB，約 8 分鐘後被系統關掉，畫面變灰，沒有說明。畫面寫的是「約幾秒到一分鐘」。
   - 原因一：每一波做一次單因素 CFA（WLSMV），記憶體約隨題數的 4 次方長。一波 2000 人時，60 題要 2 分鐘、1.7 GB。
   - 原因二：題目校準（CML）本身。缺答散在各題時，每個人缺的題不一樣，每一種作答組合都要各算一次。算 Hessian 的時間約是「組合數 × 步驟數³」。
   - 修正（kitsUI 1.0.2）：
     - 「開始計算」不再做 CFA，改成在「測驗資訊」分頁按「計算結構效度」才算。一波超過 60 題時只做特徵值和平行分析，方法段落也照著寫。
     - 「開始計算」之前先估計要算多久、要多少記憶體。超過 1 分鐘會先說要多久；超過 20 分鐘或 8 GB 會停下來，請使用者把題目分成幾個量尺分開算。
   - 修正（kits 1.0.1）：一次校準只算一次 Hessian，以前每走一步牛頓法就重算一次。35 題、約 3700 種組合的資料，校準從 132 秒降到 94 秒。
     - 估計值和以前完全一樣，SE 最多差在小數第 7 位。五組資料比對過，包括固定參數和跨波 DIF。
   - 197 題這份檔案還是算不完（估計約 28 小時、145 GB），現在會先說明並停下來。
     - 用 dexter（C++）比過，100 題也超過 3 分鐘。這是 CML 遇到散落缺答時本來的代價。

2. **kitsUI 簡易模式「分開估計」，只有一對波次標「注意」時，預設勾錯波次。**
   - 一對波次時兩波都被勾，分出來的題在這兩波之間照樣不一樣，再按一次結果相同，會一直繞圈。
   - 修正（kitsUI 1.0.2）：只有一對時，預設只分較晚的那一波。用 emo 資料驗過：分開後沒有標「注意」的題了。

### 中

3. **更新捷徑每按一次都重裝約 59 個套件（已修）。**
   - 原因：比對新舊版時看了所有套件庫。R 自己的套件庫裡留著舊的一份，雖然不會被載入，每次都被當成「舊」。
   - 修正（kitverse 1.0.2）：只比對 R 真正會載入的那一份。
   - 修正（kitverse 1.0.3）：在 Mac 和 Windows 上，用 CRAN 預先編好的版本（binary）比對。CRAN 的原始碼比 binary 新時（例如 openssl 原始碼 3.0.0、binary 2.6.0），以前每次都會重裝同一個 binary。
4. kitJoin 直向疊加（橫向串接也一樣）：沒有按「執行轉換」就疊加，結果框的標頭是【完成】，下面的黃框才說用的是沒處理過的原始資料（CSV 裡會是 8888、9999）。建議標頭改用【完成，但請注意】。（待修）
5. kitsUI 簡易模式直接上傳有 8888、9999 的 SAV 原檔：紅框寫「能計算的題目少於 2 題（…見下面的說明）」，下面沒有說明；「200 列一題都沒有作答」也不對。建議直接說「題目裡有 8888、9999，請填在遺漏值代碼」。（待修）
6. kitsUI 把 sex 勾成題目時，設計圖的位置露出 kits 的英文訊息。建議換成中文，放進提醒。（待修）
7. kitsUI 200 欄的檔案：題目預設都不勾，沒有全選，也沒有「勾開頭相同的欄」，要點 197 個框。括號寫「SPSS 的變項標籤」，但 CSV 沒有標籤。（待修）

### 低（待修）

- kitJoin 流失樣本：前期、後期的預設照上傳的順序，不照目前的順序；3 波時後期預設只有 t2。
- kitJoin 檔案上傳：視窗 800px 寬時「下移／移除」被擠到看不到；「照檔名排順序」會把自己取的波次名稱改回 t1、t2、t3，沒有提醒。
- kitsUI：換檔或換示範資料後，遺漏值代碼還留著；測驗資訊的 α 和 n = 200 在同一列，但 α 只用答滿的 85 人；197 題時設計圖的題名疊在一起。
- kitsUI 使用手冊：還寫 kitsUI 0.8.2、kits 0.25.2，沒有簡易模式；① 頁「M03 只勾 3 個月」和手冊的「全選」不一致。
- 安裝、更新的訊息：中文流程中間夾著英文；第 2 步印「Next: kitverse::kitverse_check()」，但第 3 步會自己做；Mac 的更新視窗寫「黑色視窗」，但 Mac 的終端機不是黑色。

### 沒問題的

- 一行安裝：40 秒裝完，檢查表全部 ✔，桌面有三個捷徑；KIT 套件從 KIT release 安裝。
- app 開著時按更新：更新完成，開著的 kitJoin 照樣能用（新的工作階段上傳、轉換都正常）。
- kitJoin 一般大小的資料（3 波 × 2000 人 × 200 欄）：每一步約 0.5 秒；下載的檔案用 R 驗過，數字、ID 對齊、值標籤都對。
- kitsUI emo 資料：約 4 秒算完；下載的 code.R 重跑和 app 的結果一樣；KIT 流程 ①②④ 照畫面走得通。

### 修正後的驗證

- KIT release kit-2026.12.07.4：kits 1.0.1、kitsUI 1.0.2、kitverse 1.0.3、kitJoin 1.0.1、kitDesign 0.11.0。三個 repo 的 R CMD check（main 和 v1）都通過。
- 更新捷徑，在同一個測試環境連按：
  | 版本 | 這一次裝了什麼 | 時間 |
  |---|---|---|
  | 1.0.1 → 1.0.2，第 1 次 | kitverse、kits、kitsUI、openssl | 25 秒 |
  | 1.0.2，第 2 次 | openssl（binary 沒跟上，1.0.3 修好） | 12 秒 |
  | 1.0.2 → 1.0.3，第 1 次 | kitverse | 22 秒 |
  | 1.0.3，第 2 次 | 不用裝 | 6 秒 |
- 簡易模式的時間估計（50 題、每題 0 到 3 分、2000 人、2% 散落缺答）：估計 66 秒，實際 65 秒。
- 一般 KIT 資料（每個人做一本年齡題本）不會被擋。模擬 93 題、10 本題本、3000 人：
  | 每題分數 | 沒有散落缺答 | 散落缺答 2% |
  |---|---|---|
  | 0 到 1 | 校準 0.5 秒 | 校準 2.1 秒 |
  | 0 到 2 | 校準 0.7 秒 | 校準 5.1 秒 |

### 限制、沒測到的

- 安裝時間不代表一台新電腦：這台 Mac 的 R 已經有大部分 CRAN 套件。
- 捷徑是在終端機執行 .command 檔（和雙擊後終端機做的事一樣），不是在 Finder 雙擊；瀏覽器用的是內建瀏覽器，不是 Safari。
- 時間和記憶體的估計是在這台 Mac 上量的；比較慢的電腦會更久。記憶體只量了兩個點（25 題和 35 題），比時間的估計粗。
- 沒有測：kitsUI ③ 連結、排除某些題後計分、growth.R 和 si.R；kitJoin 的 kits 作答檔、長寬轉換、格式轉換。
- 這一節只測 Mac；Windows 和 WSL 見上面。
