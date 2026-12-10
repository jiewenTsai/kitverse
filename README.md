# kitverse

English | [繁體中文](README.zh-TW.md)

Install the KIT research tools in one step and open them with one line. Installing kitverse installs:

| Package | What it is | GitHub |
|---|---|---|
| **kits** | Item calibration, linking across cohorts, scoring | [jiewenTsai/kits](https://github.com/jiewenTsai/kits) |
| **kitsUI** | KIT 量尺建構工具 (scale-building app, Shiny): `run_kitsui()` | [jiewenTsai/kitsUI](https://github.com/jiewenTsai/kitsUI) |
| **kitJoin** | KIT 資料處理工具 (data-processing app, Shiny): `run_kitjoin()` | [jiewenTsai/kitJoin](https://github.com/jiewenTsai/kitJoin) |
| **kitDesign** | The interface shared by both apps | [jiewenTsai/kitDesign](https://github.com/jiewenTsai/kitDesign) · [website](https://jiewentsai.github.io/kitDesign/) |
| **kitmcp** | Local privacy-preserving MCP server for AI assistants: `kit_mcp_config()`, `kit_mcp_doctor()` | [jiewenTsai/kitmcp](https://github.com/jiewenTsai/kitmcp) |

plus every package they need (about 90). RStudio is not needed.

## Install

### Windows: paste one line (it installs R too)

1. Press **Win+X** and choose **Terminal** (Windows 11) or **Windows PowerShell** (Windows 10).
2. Paste this line and press Enter:

   ```powershell
   irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 | iex
   ```

3. Wait until it finishes (5–15 minutes the first time). If Windows asks to allow changes, choose Yes.
4. Four shortcuts appear on the desktop, named in Chinese: one for kitsUI, one for kitJoin, one for updating (step 5), and one for cleanly uninstalling KIT tools and AI MCP links (never touches your research data).
   Double-click one of the first two to start that app; no RStudio needed. A black window stays open while the app runs;
   closing it stops the app.
5. **Updating / Uninstalling**: double-click the third shortcut ("KIT tools update", in Chinese) after closing the apps to update kitverse and all packages and remake the shortcuts; double-click the fourth shortcut ("KIT tools uninstall", in Chinese, or run `kitverse::kitverse_uninstall()`) to cleanly unregister `kitmcp`, remove the KIT R packages, and remove the desktop shortcuts without touching your data.

It installs [rig](https://github.com/r-lib/rig) first (so you can run `rig run` / `rig list` directly in PowerShell), finds R, and installs the latest R and `pak` via `rig add release` when there is none or it is older than CRAN's previous release (automatically falling back to CRAN's official installer if `rig` is unavailable; set `KITVERSE_NO_RIG=1` to skip `rig`; the old R stays). It then runs `install.R` below and makes the desktop shortcuts (`kitverse::kitverse_shortcuts()`; run it again after installing a new R). Running it twice does no harm.

**Double-click instead**: download
[KIT-install.bat](https://github.com/jiewenTsai/kitverse/releases/latest/download/KIT-install.bat) and
double-click it; it runs the same line. Windows warns about files from the internet the first time
("Windows protected your PC"): click **More info**, then **Run anyway**.

### macOS and Ubuntu: paste one line (it installs R too)

1. Open **Terminal** (macOS: Command+Space, type Terminal; Ubuntu: Ctrl+Alt+T).
2. Paste the line for your system and press Enter:

   ```bash
   # macOS
   curl -fsSL https://raw.githubusercontent.com/jiewenTsai/kitverse/main/unix/install.sh | bash
   # Ubuntu (it has wget but not curl)
   wget -qO- https://raw.githubusercontent.com/jiewenTsai/kitverse/main/unix/install.sh | bash
   ```

3. When it installs `rig` or R, it asks once for the computer's password (nothing shows while you type). By default it installs [rig](https://github.com/r-lib/rig) and runs `rig add release` (installing R + `pak` so `rig run` works in Terminal; Ubuntu also installs the system libraries the packages need), automatically falling back to CRAN's macOS `.pkg` installer or Ubuntu CRAN apt repository if `rig` cannot be downloaded.
4. Shortcuts appear on the desktop: `.command` files on macOS, launchers on Ubuntu (also in the
   application menu; on the Ubuntu desktop, right-click one and choose **Allow Launching** the first
   time). Double-click one to start the app in a terminal window; closing that window stops the app.
   The update shortcut works as on Windows.

### R already installed (any system)

1. Install R: <https://cran.r-project.org> (the latest version for Windows or macOS).
2. Open R (Windows: "R" in the Start menu; macOS: "R" in Applications), paste this line and press Enter:

   ```r
   source("https://raw.githubusercontent.com/jiewenTsai/kitverse/main/install.R")
   ```

   The first time takes about 3–10 minutes. It ends with a checklist; all ✓ means you are ready.
   If there is a ✗, take a screenshot for the workshop assistants.

Windows and macOS need no Rtools or Xcode: every package comes pre-built. RStudio, Quarto and pandoc are not
needed either (the apps save plots as PNG).

### AI Assistant Setup (`kitmcp`)

Installing `kitverse` installs `kitmcp` and all of its dependencies (`jsonlite`, `callr`, `haven`, `ggplot2`, `kits`), and automatically registers `kitmcp` with any already-installed AI clients (Claude Desktop, Antigravity, Claude Code, Gemini CLI, Codex, Cursor) via safe config merging.

- **Installed `kitverse` first, and installed an AI client later?** Double-click the **"KIT 工具更新"** desktop shortcut (or run `kitmcp::kit_mcp_register()` in R) to connect automatically, then restart your AI client.

```r
library(kitverse)
kit_mcp_doctor()                      # verify Rscript path, dependencies, and detected AI clients
kit_mcp_register()                    # safely auto-register with detected AI clients
```

For cross-platform details, path rules, and the 4-part output rule, see the [kitmcp README](https://github.com/jiewenTsai/kitmcp#readme).

<details>
<summary>Without source(): install by hand (Windows and macOS)</summary>

```r
install.packages("kitverse", repos = "https://jiewentsai.r-universe.dev", dependencies = FALSE)
kitverse::kitverse_update()   # install the packages it needs, update those that are too old
kitverse::kitverse_check()    # check this computer
```

The first line installs only kitverse. `kitverse_update()` then installs everything else from the
same places as the install line: pre-built packages from Posit Package Manager on Windows, CRAN on
macOS. (Installing the other packages straight from CRAN can find a Windows pre-built version a
day or two behind its source; R then compiles it with Rtools, or installs the older one.)

On Linux this does not work: R installs kitverse from source there, and refuses to while the
packages it needs are missing. Use the `source()` line above instead.

The first time a freshly installed R installs packages, it asks whether to use a "personal library":
answer Yes both times.
</details>

<details>
<summary>Ubuntu</summary>

The same line works (packages come pre-built from Posit Package Manager). If the checklist says a system
library is missing, run what it says, for example:

```bash
sudo apt install libuv1
```

**Ubuntu in WSL (on Windows)**: the same line works. The apps open in the Windows browser (from
kitDesign 0.11.1). If no browser opens, copy the address the terminal shows after
`Listening on` (for example `http://127.0.0.1:4321`) into the Windows browser.
</details>

## Use

```r
library(kitverse)   # attaches kits, kitsUI, kitJoin, kitDesign and lists their versions
run_kitsui()        # the scale-building app (from kitsUI)
run_kitjoin()       # the data-processing app (from kitJoin)
```

```
── Attaching core kitverse packages ─────────────────────────── kitverse 1.0.0 ──
✔ kits      1.0.0      ✔ kitJoin   1.0.0
✔ kitsUI    1.0.0      ✔ kitDesign 0.11.0
── Conflicts ─────────────────────────────────────────── kitverse_conflicts() ──
✖ kitJoin::kit_app() masks kitsUI::kit_app()
ℹ Start an app: run_kitsui() or run_kitjoin(). Check this computer: kitverse_check()
```

Like tidyverse, kitverse only installs and attaches the packages; their functions are used directly
(`run_kitsui()` comes from kitsUI, `run_kitjoin()` from kitJoin). kitverse itself only adds the
`kitverse_*()` helpers below.

The app opens in your browser. When you are done, go back to R and press Esc (the R window on macOS and
Windows) or Ctrl+C.

## When something goes wrong

| Situation | What to do |
|---|---|
| Not sure the computer is ready | `kitverse::kitverse_check()`: one line per item; at the end it really starts both apps |
| A package is "not installed" or "too old" | `kitverse::kitverse_update()`, then restart R |
| Update everything to the latest version | `kitverse::kitverse_update(all = TRUE)` |
| The checklist says a system library is missing (Linux) | Run the `sudo apt install …` it shows |

`library(kitverse)` itself never fails because another package is broken: it tells you to run
`kitverse_update()` instead.

## Before a workshop: everyone gets the same versions

The KIT packages come from the **KIT release**: one GitHub release of kitverse with the five KIT
packages, listed in `bundle/kit-bundle.dcf`. The install line, the update shortcut,
`kitverse_update()` and run.bat of kitsUI and kitJoin take the KIT packages from it first, and from
r-universe only when r-universe has a newer version or the release cannot be downloaded. r-universe
rebuilds after each push but can lag by hours (once its own deploy step failed and it stopped
updating for two days). The KIT packages are plain R, so this needs no Rtools; their other packages
still come pre-built from CRAN. Release downloads do not go through the GitHub API, so its limit of
60 requests an hour does not apply.

The GitHub Action `kit-release` makes the release by itself: every 15 minutes it compares the
versions on main of the five repositories with `bundle/kit-bundle.dcf`; when one changed, it
publishes `kit-<date>` and commits the new list to main. So a version pushed to main reaches
everyone within about 15 minutes. To publish at once: Actions → kit-release → Run workflow.

1. **About a week before**: push the versions to ship to main and wait for the `kit-release` run
   (or run `Rscript tools/release_bundle.R` by hand and push `bundle/kit-bundle.dcf`).
2. **Two days before**: `Rscript tools/check_versions.R`. One row per KIT package with the version on
   GitHub, r-universe, the release and this computer; every row should say `ok`.
3. **At the start**: everyone runs `kitverse::kitverse_check()`. The line "KIT release" says
   `current (kit-2026.12.01)` or lists what is behind; put the tag on a slide.

## Offline install at the workshop

Without internet, install from a repository on a USB drive:

```r
# the repository on the USB drive (both the KIT packages and the CRAN packages)
Sys.setenv(KITVERSE_REPO = "file:///D:/kitverse-repo", KITVERSE_CRAN = "file:///D:/kitverse-repo")
source("D:/kitverse-repo/install.R")
```

## For developers

- Loading the kitverse namespace loads no other package (NAMESPACE has no imports), so R CMD check gives
  one NOTE, "Namespaces in Imports field not imported from". This is on purpose: Imports only makes sure
  those packages get installed.
- Packages come from r-universe (<https://jiewentsai.r-universe.dev>): a CRAN-like repository with
  pre-built Windows and macOS packages that does not go through the GitHub API (with 80 people in one room,
  `remotes::install_github()` runs into GitHub's limit of 60 requests per hour).
- `Remotes:` must point at the same kitDesign tag as kitsUI and kitJoin (now `jiewenTsai/kitDesign@v0.11.1`),
  and kits at the same tag as kitsUI (now `jiewenTsai/kits@v1.0.4`);
  two different refs for one package make pak stop with "dependency conflict".
- R code must be ASCII: write symbols such as ✔ as `"\u2714"`.
