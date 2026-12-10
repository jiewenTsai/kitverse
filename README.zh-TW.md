# kitverse

[English](README.md) | 繁體中文

一次裝好、一行打開 KIT 的研究工具。裝 kitverse 就會裝好：

| 套件 | 是什麼 | GitHub |
|---|---|---|
| **kits** | 題目校準、跨世代連結、計分 | [jiewenTsai/kits](https://github.com/jiewenTsai/kits) |
| **kitsUI** | KIT 量尺建構工具（Shiny app）：`run_kitsui()` | [jiewenTsai/kitsUI](https://github.com/jiewenTsai/kitsUI) |
| **kitJoin** | KIT 資料處理工具（Shiny app）：`run_kitjoin()` | [jiewenTsai/kitJoin](https://github.com/jiewenTsai/kitJoin) |
| **kitDesign** | 兩個 app 共用的介面 | [jiewenTsai/kitDesign](https://github.com/jiewenTsai/kitDesign) · [網站](https://jiewentsai.github.io/kitDesign/zh/) |
| **kitmcp** | 本機隱私保護 AI 助手 MCP 伺服器：`kit_mcp_config()`、`kit_mcp_doctor()` | [jiewenTsai/kitmcp](https://github.com/jiewenTsai/kitmcp) |

以及它們需要的所有套件（約 90 個）。不需要 RStudio。

## 安裝

### Windows：貼一行就好（連 R 都會裝）

1. 按 **Win+X**，選「**終端機**」（Windows 11）或「**Windows PowerShell**」（Windows 10）。
2. 貼上這一行，按 Enter：

   ```powershell
   irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 | iex
   ```

3. 等它跑完（第一次約 5–15 分鐘）。如果 Windows 問「是否允許變更」，按「是」。
4. 桌面上會多四個捷徑：「**KIT 量尺建構工具**」「**KIT 資料處理工具**」「**KIT 工具更新**」「**KIT 工具解除安裝**」。雙擊前兩個就開啟 app，不需要 RStudio。
   使用時會有一個黑色視窗（Mac 是終端機視窗），app 開著時不要關它；關掉它就會關閉 app。
5. **更新／解除安裝**：雙擊桌面的「**KIT 工具更新**」（先關掉 app 的黑色視窗或終端機視窗）會把 kitverse 與所有套件更新到最新版、重建捷徑；若想乾淨移除所有 KIT 套件、AI 工具（`kitmcp`）連線與桌面捷徑，雙擊「**KIT 工具解除安裝**」（或在 R 執行 `kitverse::kitverse_uninstall()`），完全不會刪到你的研究資料。R 太舊時（大約一年後），更新工具會請你再貼一次上面那一行，裝新版的 R。

它會：先安裝 [rig](https://github.com/r-lib/rig)（R 版本管理工具，裝完後可直接於 PowerShell 輸入 `rig run` 或 `rig list` 操作 R），再找電腦上的 R；沒有，或比 CRAN 的前一版還舊（套件庫只替最新版和前一版編好套件），就透過 `rig add release` 安裝最新版 R 與 `pak`（若 `rig` 下載或安裝失敗會自動改用 CRAN 官方安裝檔，舊的 R 留著；若想跳過 `rig` 可設 `KITVERSE_NO_RIG=1`）；接著執行下面的 `install.R`；最後建桌面捷徑
（`kitverse::kitverse_shortcuts()`，換了新版 R 之後可以再執行一次）。再跑一次沒有關係。

**也可以雙擊安裝**：下載 [KIT-install.bat](https://github.com/jiewenTsai/kitverse/releases/latest/download/KIT-install.bat)，
雙擊它，做的事和上面那一行一樣。Windows 第一次會擋從網路下載的檔案（「Windows 已保護您的電腦」）：按「**其他資訊**」，再按「**仍要執行**」。

### macOS 與 Ubuntu：貼一行就好（連 R 都會裝）

1. 打開「**終端機**」（macOS：按 Command+空白鍵，輸入 Terminal；Ubuntu：按 Ctrl+Alt+T）。
2. 貼上你的系統那一行，按 Enter：

   ```bash
   # macOS
   curl -fsSL https://raw.githubusercontent.com/jiewenTsai/kitverse/main/unix/install.sh | bash
   # Ubuntu（預設有 wget，沒有 curl）
   wget -qO- https://raw.githubusercontent.com/jiewenTsai/kitverse/main/unix/install.sh | bash
   ```

3. 要裝 `rig` 或 R 時，它會問一次這台電腦的密碼（輸入時畫面不會顯示）。預設會先安裝 [rig](https://github.com/r-lib/rig) 並透過 `rig add release` 安裝對應系統與晶片的最新版 R 與 `pak`（終端機可直接用 `rig run`），Ubuntu 也會裝好套件需要的系統函式庫；若 `rig` 無法下載，會自動改用 CRAN 官方安裝檔（macOS）或 CRAN apt 套件庫（Ubuntu）。
4. 桌面上會多四個捷徑：macOS 是 `.command` 檔，Ubuntu 是啟動器（應用程式選單裡也有；Ubuntu 桌面上的捷徑第一次要按右鍵，選「**允許啟動**」）。
   雙擊就在終端機視窗開啟 app；關掉這個視窗就會關閉 app。「KIT 工具更新」與「KIT 工具解除安裝」和 Windows 一樣。

### 已經有 R（任何系統）

1. 裝 R：<https://cran.r-project.org>（Windows、macOS 都選最新版）。
2. 打開 R（Windows：開始選單的「R」；macOS：應用程式裡的「R」），貼上這一行，按 Enter：

   ```r
   source("https://raw.githubusercontent.com/jiewenTsai/kitverse/main/install.R")
   ```

   第一次約 3–10 分鐘。最後會印出一張檢查表，全部是 ✓ 就好了；有 ✗ 的話，請把畫面截圖給助教。

Windows 與 macOS 不用裝 Rtools 或 Xcode：所有套件都是編好的版本。也不用裝 RStudio、Quarto 或 pandoc：
兩個 app 存的圖都是 PNG。

### AI 助手連線設定（`kitmcp`）

安裝 `kitverse` 時會一併裝好 `kitmcp` 及其所有相依套件（`jsonlite`、`callr`、`haven`、`ggplot2`、`kits`），並自動安全合併註冊到本機**已安裝**的 AI 助手（Claude Desktop、Antigravity、Claude Code、Gemini CLI、Codex、Cursor，不會覆蓋其他設定）。

- **若先裝 `kitverse`，之後才裝 AI 工具**：裝好後只要雙擊桌面的「**KIT 工具更新**」捷徑（或在 R 執行 `kitmcp::kit_mcp_register()`）就會自動連上，重開 AI 工具即可使用。

```r
library(kitverse)
kit_mcp_doctor()                      # 檢查 Rscript 路徑、相依套件與已偵測到的 AI 工具
kit_mcp_register()                    # 自動安全註冊到本機已安裝的 AI 工具
```

詳細跨平台說明與 AI 輸出規範請見 [kitmcp 說明文件](https://github.com/jiewenTsai/kitmcp#readme)。

<details>
<summary>不想用 source()：自己裝（Windows、macOS）</summary>

```r
install.packages("kitverse", repos = "https://jiewentsai.r-universe.dev", dependencies = FALSE)
kitverse::kitverse_update()   # 裝它需要的套件、更新太舊的套件
kitverse::kitverse_check()    # 檢查這台電腦
```

第一行只裝 kitverse。`kitverse_update()` 再從和安裝那一行一樣的地方裝其他套件：Windows 用 Posit Package Manager 編好的版本，macOS 用 CRAN。（其他套件直接從 CRAN 裝的話，CRAN 的 Windows 安裝檔有時比原始碼晚一兩天，R 會用 Rtools 編譯，或裝舊一版。）

Linux 不能這樣裝：R 在 Linux 從原始碼裝 kitverse，它需要的套件還沒裝時會拒絕安裝。請用上面 `source()` 那一行。

剛裝好的 R 第一次安裝套件時，會問要不要用「個人的套件資料夾」（personal library）：兩次都回答「是／Yes」。
</details>

<details>
<summary>Ubuntu</summary>

同一行就可以（套件從 Posit Package Manager 拿編好的版本）。如果檢查表說缺少系統函式庫，照它寫的執行，例如：

```bash
sudo apt install libuv1
```

**WSL 裡的 Ubuntu（Windows 上）**：同一行就可以。app 會在 Windows 的瀏覽器打開（kitDesign 0.11.1 起）。沒有打開的話，把終端機 `Listening on` 後面的網址（例如 `http://127.0.0.1:4321`）貼到 Windows 的瀏覽器。
</details>

## 使用

```r
library(kitverse)   # 載入 kits、kitsUI、kitJoin、kitDesign，列出版本
run_kitsui()        # 量尺建構工具（kitsUI 的函式）
run_kitjoin()       # 資料處理工具（kitJoin 的函式）
```

```
── Attaching core kitverse packages ─────────────────────────── kitverse 1.0.0 ──
✔ kits      1.0.0      ✔ kitJoin   1.0.0
✔ kitsUI    1.0.0      ✔ kitDesign 0.11.0
── Conflicts ─────────────────────────────────────────── kitverse_conflicts() ──
✖ kitJoin::kit_app() masks kitsUI::kit_app()
ℹ Start an app: run_kitsui() or run_kitjoin(). Check this computer: kitverse_check()
```

和 tidyverse 一樣：kitverse 只負責裝好、載入這些套件，函式直接用各套件自己的
（`run_kitsui()` 是 kitsUI 的、`run_kitjoin()` 是 kitJoin 的）。kitverse 自己只多了下面這幾個 `kitverse_*()`。

瀏覽器會自動打開 app。用完回到 R 按 Esc（macOS、Windows 的 R 視窗）或 Ctrl+C 關掉。

## 出問題時

| 情況 | 怎麼做 |
|---|---|
| 不確定電腦能不能用 | `kitverse::kitverse_check()`：一項一行，最後會把兩個 app 真的開起來試 |
| 說有套件「沒有安裝」或「版本太舊」 | `kitverse::kitverse_update()`，再重新開 R |
| 想更新到最新版 | `kitverse::kitverse_update(all = TRUE)` |
| 檢查表說缺少系統函式庫（Linux） | 照它寫的 `sudo apt install …` |

`library(kitverse)` 本身不會因為別的套件壞掉而失敗：套件有問題時它會說要執行 `kitverse_update()`。

## 工作坊前：確保每個人都是同樣的版本

KIT 的套件從 **KIT release** 裝：kitverse 的一個 GitHub release，放五個 KIT 套件，清單在 `bundle/kit-bundle.dcf`。安裝指令、「KIT 工具更新」捷徑、`kitverse_update()`，以及 kitsUI、kitJoin 的 run.bat，都先從它裝 KIT 的套件；只有 r-universe 的版本比較新，或 release 下載不到時，才改用 r-universe。r-universe 在每次推上 GitHub 後會重建，但可能落後幾個小時（曾經它自己的發布步驟出錯，兩天沒有更新）。KIT 的套件都是純 R，不需要 Rtools；它們用到的其他套件照樣從 CRAN 裝預先建好的版本。release 的下載不經過 GitHub API，不會碰到每小時 60 次的限制。

GitHub Action `kit-release` 會自己做 release：每 15 分鐘比一次五個套件 main 上的版本和 `bundle/kit-bundle.dcf`；有一個不同，就發布 `kit-<日期>`，並把新的清單 commit 到 main。所以版本推上 main 後，大約 15 分鐘內每個人都裝得到。要馬上發布：Actions → kit-release → Run workflow。

1. **大約一週前**：把要用的版本推上 main，等 `kit-release` 跑完（或自己執行 `Rscript tools/release_bundle.R`，再推 `bundle/kit-bundle.dcf`）。
2. **兩天前**：執行 `Rscript tools/check_versions.R`。每個 KIT 套件一列，列出 GitHub、r-universe、release 與這台電腦的版本；每一列都要是 `ok`。
3. **現場一開始**：每個人跑 `kitverse::kitverse_check()`。「KIT release」那一行會寫 `current (kit-2026.12.01)`，或列出哪些落後；投影片上放這個標籤。

## 工作坊現場的離線安裝

沒有網路時，從 USB 的套件庫安裝：

```r
# USB 上的套件庫（KIT 的套件與 CRAN 的套件都在裡面）
Sys.setenv(KITVERSE_REPO = "file:///D:/kitverse-repo", KITVERSE_CRAN = "file:///D:/kitverse-repo")
source("D:/kitverse-repo/install.R")
```

## 給開發者

- 載入 kitverse 的 namespace 不會載入任何其他套件（NAMESPACE 沒有 import），所以 R CMD check
  會有一個 NOTE「Namespaces in Imports field not imported from」：這是故意的。Imports 只是讓這些套件被裝好。
- 套件從 r-universe（<https://jiewentsai.r-universe.dev>）裝：像 CRAN 一樣的套件庫，有 Windows、macOS 編好的
  版本，而且不經過 GitHub API（80 人在同一個會場用 `remotes::install_github()` 時，GitHub 每小時 60 次的限制會被用完）。
- `Remotes:` 的 kitDesign 要和 kitsUI、kitJoin 指向同一個 tag（現在是 `jiewenTsai/kitDesign@v0.11.1`），
  kits 要和 kitsUI 指向同一個 tag（現在是 `jiewenTsai/kits@v1.0.4`）：
  同一個套件有兩個不同的來源時，pak 會停在「dependency conflict」。
- R 程式碼只能用 ASCII：✔ 這類符號要寫成 `"\u2714"`。
