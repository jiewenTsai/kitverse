# kitverse 1.0.22

* `kitverse_update(all = TRUE)` (and so the update shortcut) updates a KIT package only when the repositories have a higher version. Since R 4.6.0, `old.packages()` also lists a package of the same version when the repository built it later than the installed copy; r-universe builds the KIT packages again after every commit, so every such commit made the next update install kits, kitJoin, kitsUI and kitmcp again from the KIT release, the same versions, minutes per package on a lab computer. The other packages keep R's rule.

# kitverse 1.0.21

* The proxy check (here and in `install.R`) reads the proxy's answer without blocking: on Linux and macOS a blocking read never returned, whatever its timeout, once httpuv had listened in the same R (as after `kitverse_check()`), so `kitverse_update()` could hang when a proxy was set. R CMD check hung in the new tests on Ubuntu and macOS for the same reason.

# kitverse 1.0.20

* `kitverse_update()` and the update shortcut check the proxy first, as `install.R` does: when `https_proxy` / `http_proxy` names a proxy that does not answer, they say so in Chinese (with any user name and password hidden), update without it when the internet can be reached without it, and otherwise add the proxy to the message shown when the update fails. Called by itself, `kitverse_update()` puts the proxy settings of the R session back afterwards.
* The proxy check (here and in `install.R`) sends a CONNECT request and waits for an HTTP answer: on Windows, R sometimes reports a connection to a local port where nothing listens, and a proxy that does not exist was then taken for one that works.

# kitverse 1.0.19

* After an update that installs kitmcp, `kitverse_update()` stops the kitmcp servers that AI tools started before the update (they kept running the old code); the tools start new ones when they next need kitmcp. A server that cannot be stopped is still listed with the command to stop it. `options(kitverse.stop_old_mcp = FALSE)` only lists them.
* The release workflow purges jsDelivr until it serves the new list, and leaves a warning in the run when it still does not after 15 minutes.
* kitverse, kitsUI and kitmcp name the same kits ref in `Remotes` (`jiewenTsai/kits@v1.0.5`), so the R CMD check workflow resolves its dependencies again.

# kitverse 1.0.18

* After an update that installs kitmcp, `kitverse_update()` lists the kitmcp servers that AI tools are still running from before the update (they keep the old code until the tool is quit completely), with the command to stop them.
* Needs kitmcp 0.6.13 to get the same warning from the AI side: a kitmcp server that runs an older version than the one installed says so in every tool result, and its provenance footer shows the version it really runs (it used to read the new number from disk).

# kitverse 1.0.17

* Windows shortcuts: `.cmd` launchers are made only for apps without a `.lnk`, and removed once all `.lnk` shortcuts can be made (no more pairs of icons with the same name).
* The release list is also read with Windows' own downloader when R's libcurl is blocked.
* `install.ps1` downloads `install.R` to an English-only folder (C:\Users\Public) when TEMP has a Chinese user name, so the jsDelivr fallback still applies.
* Offline with kitverse already installed, the installer says it cannot reach the repositories instead of "the repository has NA".

# kitverse 1.0.16

* Behind a campus proxy, the check that the apps start no longer sends 127.0.0.1 through the proxy (it reported good installs as failed); `install.ps1` sets `no_proxy` for local addresses.
* When raw.githubusercontent.com cannot be read, the release list comes from the GitHub release itself (always the newest) before jsDelivr; each release refreshes jsDelivr's cached copies.
* `install.bat` saves the installer and reads it as UTF-8, so Windows PowerShell 5.1 shows Chinese text and recognises AppLocker messages when the file comes from jsDelivr.
* A host that does not answer is skipped after 20 seconds instead of holding each download for 15 minutes; the release list is read with a 30-second limit.
* Stale `00LOCK` folders are removed before dependencies are installed, too.
* When `.cmd` launchers replace shortcuts, the installer says how to start the apps from R if a lab policy blocks them.

# kitverse 1.0.15

* Shortcuts and launchers on macOS use an Rscript path that survives an R upgrade (Homebrew `/opt/homebrew/bin/Rscript`, CRAN `R.framework/Resources`).
* `kitverse_uninstall()` removes KIT packages from every library that has them and lists the ones it could not remove (a library without write permission).
* The updater registers kitmcp once (it was registered twice).
* `install.R` says the repositories cannot be reached instead of "kitverse NA"; `install.ps1` warns when `KITVERSE_RSCRIPT` points to an R that is too old; `install.bat` strips a byte-order mark before running the installer.

# kitverse 1.0.14

* Windows desktop shortcuts are made with `powershell -EncodedCommand`, which a lab execution policy does not block; when PowerShell cannot make `.lnk` files at all (Constrained Language Mode), `.cmd` launchers are put on the desktop instead (also found when the desktop is redirected to H: or OneDrive).
* A shortcut whose app cannot start now shows the error and waits for Enter instead of closing at once.
* Downloads fall back to jsDelivr when raw.githubusercontent.com is limited or blocked (`install.bat`, `install.ps1`, `install.R`, `kitverse_release()` and the release install), and stale `00LOCK` folders older than 10 minutes are removed before installing.

# kitverse 1.0.13

* Windows computer labs: `install.ps1` stops early with a clear message when a system policy (AppLocker) blocks R, downloads `install.R` with PowerShell and hands the Windows proxy to R, and no longer prints "完成" when packages, the computer check or the desktop shortcuts failed (`install.R` now exits 2 or 3; `install.sh` reads the same codes).
* Downloads allow up to 15 minutes per file (`install.R`, `kitverse_update()`, KIT release installs) so a whole class downloading at once does not drop packages, and Windows skips an unreachable certificate revocation check.

# kitverse 1.0.7

* `kitverse_update()` now automatically calls `kitmcp::kit_mcp_register("auto")` when packages are up to date, ensuring AI clients stay synced even when updated directly from RStudio or an older R version.
* `kitverse_check()` now reports an `AI MCP (kitmcp)` status row and warns if multiple R installations have mismatched `kitmcp` versions.

# kitverse 1.0.6

* `install.R` and the 「KIT 工具更新」 desktop shortcut now call `kitmcp::kit_mcp_register("auto")` automatically so already-installed AI clients are connected during setup and later-installed AI clients connect automatically on update without manual JSON editing.

# kitverse 1.0.5

* Added `kitmcp` (`jiewenTsai/kitmcp`) as a core package in `kitverse` (`Imports`, `Remotes`, `ktv_core()`, and `KTV_KIT_PKGS`), so `install.R`, `kitverse_update()`, and `library(kitverse)` install, load, and check `kitmcp` and all of its dependencies together.
* Updated `README.md`, `README.zh-TW.md`, and startup banner to document `kit_mcp_doctor()` and `kit_mcp_config()`.
* The installers' closing message and the README say three desktop shortcuts, not two: the
  third is 「KIT 工具更新」.

# kitverse 1.0.4

* The one-line installer's steps are in Chinese, like the rest of the installation.
* `kitverse_update()` prints "Next: kitverse::kitverse_check()" only in an interactive R: the
  installer and the update shortcut check the computer themselves right after.
* On macOS and Linux the update shortcut and its messages say 「終端機視窗」, not 「黑色視窗」
  (that is the Windows console). The Chinese README says so too.
* `windows/install.ps1` uses the newest R on the computer when there is more than one, and says so.
  Before, it took the R in the registry, which can be an older R (a computer with R 4.5.3 and
  4.6.2 used 4.5.3, and its shortcuts too).
* README: the manual install installs kitverse alone (`dependencies = FALSE`) and lets
  `kitverse_update()` install the rest, from Posit Package Manager on Windows. Linux uses the
  `source()` line: R installs kitverse from source there and needs its packages first. A note
  for Ubuntu in WSL.
* Remotes point at kitDesign 0.11.1 (`jiewenTsai/kitDesign@v0.11.1`), the same tag as kitsUI and
  kitJoin.
* Remotes point at kits 1.0.2 (`jiewenTsai/kits@v1.0.2`).

# kitverse 1.0.3

* On a Mac or Windows with CRAN's R, the update compares with the pre-built versions, which it
  installs. A package whose source is newer than its pre-built version (CRAN builds the binaries a
  day or two later; openssl 3.0.0 against 2.6.0) was installed again, the same version, on every
  update.

# kitverse 1.0.2

* The update shortcut ("KIT 工具更新") and `kitverse_update(all = TRUE)` no longer reinstall
  packages that are up to date. `utils::old.packages()` also lists an older copy in R's own
  library under a newer copy in the user library; that copy is never loaded, but it was
  reinstalled (about 60 packages on a Mac) on every update. Only the copy R loads counts now.

# kitverse 1.0.1

* One click of the update shortcut ("KIT 工具更新") now updates everything. Updating from 0.6.6
  to the 1.0 release on Windows needed two clicks: the first updated kitverse and the CRAN
  packages, the second kitsUI and kitJoin.
  * `kitverse_update()` tries a package again (at most twice) when it is still missing, too old,
    or older than the KIT release after a round. Before, a package was tried only once per update.
  * CRAN packages are installed before the KIT packages from the KIT release, so these find the
    versions they need.
  * `kitverse_update()` loads all of kitverse first, so installing a new kitverse in the middle of
    an update no longer breaks the rest of it.
  * The update shortcut takes kitverse from the KIT release on GitHub first, so step 2 runs the
    new kitverse.
* The KIT packages come from the KIT release on GitHub first, not from r-universe, which can lag
  by hours. r-universe is used when it has a newer version, or when the release did not install
  (on the second try). It never replaces an installed KIT package with an older one. This holds
  for the install line, the update shortcut and `kitverse_update()`; run.bat of kitsUI and kitJoin
  1.0.1 does the same.
* The GitHub Action `kit-release` makes the KIT release by itself: every 15 minutes it compares the
  versions on main of the five KIT repositories with `bundle/kit-bundle.dcf`, and when one changed
  it publishes the release and commits the new list. `tools/release_bundle.R` gains `--if-changed`
  and `--dry-run`, adds `.2`, `.3`, ... to a tag that is taken, and pushes with `GH_TOKEN` in
  Actions.
* At the end, `kitverse_update()` lists each package that did not update (installed version and
  what is needed), and says in Chinese to close every KIT app window and update again. The update
  shortcut then says the update is not finished instead of "更新完成".

# kitverse 1.0.0

* Needs kits 1.0.0, kitsUI 1.0.0, kitJoin 1.0.0 and kitDesign 0.11.0. `Remotes:` now points at
  `jiewenTsai/kits@v1.0.0` (the same tag as kitsUI) and `jiewenTsai/kitDesign@v0.11.0` (the same tag
  as kitsUI and kitJoin).
* `kitverse_check()` saves the test plot the way kitsUI 1.0 does: a ggplot drawn to PNG with ragg.
  Before, it called `kits::kits_save_plot()`, which kits 1.0 removed, so the check said
  "plot (HTML)" failed.
* No more pandoc: kitsUI 1.0 saves every plot as PNG and kitJoin saves no plots, so nothing needs
  pandoc. `kitverse_pandoc()` is gone, `kitverse_update()` no longer installs pandoc, and
  `kitverse_check()` no longer has the "Pandoc" and "PNG plots (optional) / webshot2" items.
  kitverse no longer needs rmarkdown.

# kitverse 0.6.6

* A fresh install got the KIT packages of r-universe even when the KIT release on GitHub was newer,
  if kitverse itself had not changed (kit-2026.12.04: kits 0.26.2 and kitsUI 0.9.3 instead of
  0.27.0 and 0.9.4; the checklist then said the release was newer). `kitverse_update()` now
  counts KIT packages older than the release as too old, also without `all = TRUE`, so
  `install.R` (step 2) installs them from the release.

# kitverse 0.6.5

* Windows installs CRAN packages from Posit Package Manager's binaries
  (`https://packagemanager.posit.co/cran/latest`), like Ubuntu: on 2026-12-03 they were complete
  for what kitverse needs, while two of CRAN's Windows binaries (haven, xfun) were older than the
  source. macOS stays on CRAN, whose macOS binaries are complete (Posit Package Manager lacks about
  2,700, shiny among them).
* Homebrew's R on a Mac has no pre-built packages, so every install and update compiled RTMB,
  stringi and the rest from source (the first run of the update shortcut took a long time). Now:
  * `unix/install.sh` looks for CRAN's R (R.framework) first, and when the only R is Homebrew's,
    it installs CRAN's R next to it (Homebrew's R is left alone); the shortcuts then use CRAN's R.
  * `kitverse_check()` notes an R without pre-built packages on a Mac.
  * `kitverse_update(all = TRUE)` (the update shortcut) on such an R updates only the KIT packages,
    not every package with a newer version on CRAN.
  * `kitverse_update()` reinstalls packages with compiled code that another R on the Mac built
    (Homebrew's R and CRAN's R share the personal library), so CRAN's R does not load them.

# kitverse 0.6.4

* One-line install on macOS and Ubuntu, like Windows: `unix/install.sh` (macOS:
  `curl -fsSL …/unix/install.sh | bash`; Ubuntu, which has wget but not curl:
  `wget -qO- …/unix/install.sh | bash`). It installs R when there is none or it is too old (macOS:
  CRAN's installer for Apple or Intel chips; Ubuntu: CRAN's apt repository and the system libraries
  the pre-built packages need), then runs `install.R`. Tested from scratch in an Ubuntu 24.04
  container: R installed with sudo as a normal user, every check passed, both apps started.
* `kitverse_shortcuts()` now makes shortcuts on macOS (`.command` files on the desktop, opened in
  Terminal) and Linux (`.desktop` launchers on the desktop and in the application menu), and
  `install.R` calls it on every system. The tips say 「終端機視窗」 outside Windows, and the update
  shortcut shows the install line of the system when R is too old.
* Windows: a double-click installer, `KIT-install.bat`, attached to every KIT release
  (`releases/latest/download/KIT-install.bat`); it runs the same PowerShell line.
* Needs kitsUI 0.9.3.

# kitverse 0.6.3

* Needs kitsUI 0.9.0: a new tab 「簡易模式」 calibrates a wide table of item scores at once (for
  example five items in G1–G3 and four in G4 with three common items), checks the common items
  across waves (0.43 logits and significant, the ETS category A boundary), and gives the abilities
  one row per person for SEM, with references, a method paragraph and a lavaan growth example.
  The R code of 「用 R 怎麼做」 is in the tidyverse style.
* Needs kits 0.26.2: the examples, vignettes and teaching scripts are in the tidyverse style; every
  result is identical.
* `kitverse_check()` and the update shortcut bring an older kits or kitsUI up to date.

# kitverse 0.6.2

* Needs kitJoin 0.11.2: adding many large files is faster (10 files of 6,000 rows × 600 columns:
  about 24 s → 17 s for SAV, 35 s → 18 s for CSV on a test computer) and shows a progress bar.
  `kitverse_check()` and the update shortcut bring an older kitJoin up to date.

# kitverse 0.6.1

* The KIT release files are also on the branch `kit-release`, downloaded from
  raw.githubusercontent.com first, with the GitHub release as the second address. On a Windows
  computer R could not open the release downloads on github.com ("SSL connect error": github.com uses
  a newer Sectigo root that R there did not know), while raw.githubusercontent.com worked.
* Each file is downloaded first and tried in turn: the first address, again without the certificate
  revocation check that some networks block (Windows), with Windows' own downloader, then the second
  address. Before, one failed download only showed R's error and the old version stayed.
* After installing from the release, the install line says plainly which KIT package is still not the
  release's version and what to do (close every app window, paste the line again).

# kitverse 0.6.0

* **KIT release on GitHub** as a fallback for r-universe. `tools/release_bundle.R <tag>` builds the
  five KIT packages, puts them in one GitHub release of kitverse and lists them in
  `bundle/kit-bundle.dcf`. The install line (`install.R`, also behind the Windows one-liner),
  `kitverse_update()` and `kitverse_check()` read that list: when r-universe has an older version of a
  KIT package (or none), it is installed from the release instead. The KIT packages are plain R, so
  Windows and macOS need no Rtools or Xcode; the packages they need still come pre-built from CRAN.
  Found when r-universe stopped updating on 2026-11-04 (its own deploy step failed) and the Windows
  installer kept giving kitJoin 0.10.2.
* New `kitverse_release()` reads the list. `kitverse_check()` has a line "KIT release": current, or
  which packages are behind. `kitverse_update(all = TRUE)` also brings KIT packages up to the release.
* `tools/check_versions.R`: before a workshop, the version of each KIT package on GitHub, r-universe,
  the release and this computer, side by side.
* `KITVERSE_BUNDLE` (install line) and `options(kitverse.bundle = )` point to another copy of the list,
  for example on the workshop USB drive.

# kitverse 0.5.9

* Needs kitJoin 0.11.0: a new page 「篩選與摘要」 (filter rows, pick columns, sort, group summary),
  wide-to-long column names set by clicking instead of regular expressions, and SPSS measurement
  levels (nominal, ordinal, scale) kept in downloaded SAV files. `kitverse_check()` and the update
  shortcut bring an older kitJoin up to date.

# kitverse 0.5.8

* `kitverse_validation()` lists the validation reports of kitverse and its core packages, or opens
  one (`kitverse_validation("kits")`, or `"criteria"` for the standard).
* `inst/validation/`: the cross-package validation (metamorphic relations of kits, kitsUI and
  kitJoin, the mutation runner and results, the fault history of the five packages).
  A fourth relation for `kitsui_score()` covers the linking error in `se_total`; the kitJoin
  wide -> long -> wide relation now asks for the column order only with `names_sort = TRUE`.
* Needs kits 0.26.1, kitsUI 0.8.8, kitJoin 0.10.2 and kitDesign 0.8.0.

# kitverse 0.5.7

* Needs kitsUI 0.8.7: the downloaded R code of a round gives the same result as the app when an
  item has a score category problem (before, `kits_item()` stopped there, e.g. with only M03 3 and
  36 months picked). `kitverse_check()` and the update shortcut bring an older kitsUI up to date.

# kitverse 0.5.6

* Needs kits 0.26.0: its demo data `kitm03` now has the real M03 children's aggregates at 60 and 72
  months (before, these two waves borrowed the M36 ones). `kitverse_check()` and the update shortcut
  bring an older kits up to date.

# kitverse 0.5.5

* `kitverse_shortcuts()` works on a Windows whose system language is not Chinese: the shortcuts are saved
  under an ASCII name and then renamed (Windows' shortcut maker cannot save a Chinese name there, "Unable
  to save shortcut"), and the paths come back to R as UTF-8. Found by the clean-Windows install test, where
  installing R and every package took about one minute.

# kitverse 0.5.4

R that has become too old. r-universe and CRAN build Windows packages only for CRAN's current and previous R
release; on an older R, updating needs Rtools to compile, which participants do not have.

* `windows/install.ps1` installs the latest R also when the R it finds is older than CRAN's previous release
  (read from CRAN's `VERSION-INFO.dcf`; 4.2 when CRAN cannot be reached). The old R stays; the packages are
  installed for the new R and the desktop shortcuts point at it.
* The update shortcut checks the same first; when R is too old it updates nothing and says to paste the
  install line again.
* `kitverse_check()` notes an R older than CRAN's previous release.

# kitverse 0.5.3

* The update shortcut and `install.R` install kitverse only when the repository has a newer version: a
  newer kitverse installed from GitHub was replaced by the older one on r-universe, which had no
  `kitverse_shortcuts()`, and the update stopped with an error.
* The update shortcut skips remaking the shortcuts when the installed kitverse cannot make them.
* `kitverse_pandoc()`: when the download fails (for example "SSL connect error", which some antivirus
  programs cause), Windows tries again with its own connection (wininet), and the message says what to do.

# kitverse 0.5.2

* `kitverse_pandoc()` (and so `kitverse_update()` and the update shortcut) uses the pandoc that RStudio or
  Quarto installed before downloading one. R started outside RStudio (the desktop shortcuts) did not know
  about RStudio's pandoc and downloaded 20–40 MB that the computer already had.

# kitverse 0.5.1

* A third desktop shortcut, "KIT 工具更新" (KIT tools update): double-click it (with the apps closed) to
  install the newest kitverse, update every package to its newest version (`kitverse_update(all = TRUE)`)
  and remake the shortcuts. The window waits for Enter so the result can be read. The app shortcuts never
  update by themselves.
* `windows/install.ps1`: only `R-x.y.z` folders count when looking for R (another folder such as `bin` next
  to them printed an error).

# kitverse 0.5.0

* Windows installer: `irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 | iex`
  in PowerShell finds R 4.2 or newer (or installs the latest R from CRAN, silently), runs `install.R`, and
  ends with desktop shortcuts. Participants need neither RStudio nor to type R code.
* `kitverse_shortcuts()`: on Windows, a desktop shortcut for each app (named after the tool in Chinese),
  running this R's `Rscript.exe -e "kitsUI::run_kitsui()"` (or `run_kitjoin()`). `install.R` calls it at the end.
* Internal helpers are renamed from `kv_*` to `ktv_*`.

# kitverse 0.4.6

* `R CMD check` has no NOTE: kitverse imports the core packages only so that installing kitverse installs
  them, and the check wanted each of them used in the code. An internal function that is never called now
  names one function from each (`kv_imports()`), so loading kitverse still loads none of them.

# kitverse 0.4.5

* Needs kitDesign 0.7.1, kitsUI 0.8.4 and kitJoin 0.7.6. The app headers list the main packages first
  and the date last, each version with a "v": "kitsUI v0.8.4 · kits v0.25.2 · 2026-11-02",
  "kitJoin v0.7.6 · 2026-11-02".

# kitverse 0.4.4

* Needs kitDesign 0.7.0, kitsUI 0.8.3 and kitJoin 0.7.5. kitDesign 0.7.0 only adds components
  (`kit_dt()`, `kit_scope_bar()`, for kitItemBank 0.2.0); nothing changes on screen.

# kitverse 0.4.3

* Needs kitDesign 0.6.1, kitsUI 0.8.2 and kitJoin 0.7.4: in kitsUI, 「用這一回合的固定檔開始下一回合」
  updates ① again, and plots in closed sections no longer open squashed.

# kitverse 0.4.2

* Needs kitDesign 0.6.0, kitsUI 0.8.0 and kitJoin 0.7.3: the plot toolbar in kitsUI saves PNGs at
  2100 pixels / 300 dpi and SVGs for papers.

# kitverse 0.4.1

## Fixes

* Needs kitDesign 0.5.2, kitsUI 0.7.2 and kitJoin 0.7.2: downloads in the apps no longer fail with
  "Not Found" in Firefox with a "document viewer" add-on such as Google PDF Viewer (the download
  buttons are no longer links an add-on can take over). `kitverse_update()` installs them, and
  `library(kitverse)` says when an older one is installed.

# kitverse 0.4.0

## Changes you can see

* kitverse installs **pandoc** when R cannot find one. kitsUI saves plots as one html file, which
  needs pandoc; RStudio and Quarto come with it, but a computer with only R has none, so the plot
  downloads did not work in the local version. `kitverse_update()` (and `install.R`) now
  downloads pandoc 3.7.0.2 into kitverse's data folder and sets `RSTUDIO_PANDOC` in `~/.Renviron`,
  so every new R session finds it, however the app is started. New `kitverse_pandoc()` does this
  on its own. Pandoc comes from its GitHub release files (not the GitHub API).
* `kitverse_check()` has three new items: **Pandoc**; **Saving files**, which saves one file of
  each kind the apps offer (a plot as html the way kitsUI does, CSV, csv.gz, SAV, zip); and
  **PNG plots (optional)** for `kits::kits_save_plot(png = )`, which needs webshot2 and Chrome but
  is not used by the apps.

## Under the hood

* Quarto is not needed: kitsUI only looks in the RStudio and Quarto folders to find their pandoc.
  kitJoin and kitDesign call no outside programs; zip, SAV and CSV come from R packages.
* `Imports: rmarkdown` (htmlwidgets finds pandoc through it).

# kitverse 0.3.0

## Changes you can see

* Colors like tidyverse (with the cli package): ✔ green, ✖ red, package names blue, grey rules.
  Consoles without colors (for example Windows Rgui) get plain text.
* When this R session has an older version of a package loaded than the one installed (a package
  was updated while loaded), `library(kitverse)` and `kitverse_check()` say to restart R instead
  of running `kitverse_update()`. This also explains warnings such as
  "internal error ... in R_decompress1".

## Under the hood

* `Imports: cli` (already installed with dplyr and friends).

# kitverse 0.2.0

## Changes you can see

* Works like tidyverse: `library(kitverse)` attaches kits, kitsUI, kitJoin and kitDesign, and
  their own functions are used directly (`run_kitsui()` from kitsUI, `run_kitjoin()` from
  kitJoin). `kitsui()` and `kitjoin()` are gone; kitverse only exports the `kitverse_*()` helpers.
* `library(kitverse)` prints like tidyverse: a rule with the kitverse version, the core packages
  in two columns with ✔ and their versions, and the conflicts. A package that is missing, too old
  or fails to load gets ✖, the reason and "Run kitverse::kitverse_update()"; the others still
  load (for example kits loads when only bslib is too old).
* New `kitverse_conflicts()`: core functions that mask functions in other attached packages
  (kitsUI and kitJoin both export `kit_app()`).
* All messages are in English.
* README: a table with each package's GitHub link; kitJoin is 「KIT 資料處理工具」.

## Under the hood

* Requires kitDesign 0.5.0, kitsUI 0.6.0 and kitJoin 0.7.0. `Remotes:` points at
  `jiewenTsai/kitDesign@v0.5.0`, the same tag as both apps (two refs for one package make pak
  stop with "dependency conflict").

# kitverse 0.1.0

* First version. Installing kitverse installs kits, kitsUI, kitJoin, kitDesign and everything
  they need; loading the kitverse namespace loads none of them, so the check and the update still
  work when a package is broken.
* `kitverse_check()`: R, package library, versions, loading, Linux system libraries (`ldd`, with
  the `sudo apt install` to run), temporary folder and fonts; then really starts both apps.
* `kitverse_update()`: installs missing and too-old packages in a separate R.
* `install.R`: the one line for workshop participants (personal library, r-universe, Posit
  Package Manager on Ubuntu/Debian, update, check).
* CI: R CMD check on Linux, Windows and macOS (starts both apps), and a manual install test from
  r-universe.
