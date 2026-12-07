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
- macOS、離線 USB 安裝、完全沒有 R 的 Windows。
