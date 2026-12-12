# Desktop shortcuts: double-click to start an app (or to update), no RStudio needed
#
# Windows: .lnk files (below). macOS: .command files on the desktop, which open in Terminal.
# Ubuntu: .desktop launchers on the desktop and in the application menu, run in a terminal.
#
# On Windows, one shortcut per app on the desktop. Each runs this R's Rscript.exe with
# -e "kitsUI::run_kitsui()" (or run_kitjoin()): a console window opens, then the app opens in the
# browser. Closing that window stops the app. A third shortcut updates the packages
# (ktv_shortcut_update()). The shortcuts are made by PowerShell (WScript.Shell),
# which every Windows has; the desktop folder is the one Windows reports, so a desktop moved into
# OneDrive is found too.

#' Make desktop shortcuts for the two apps and for updating
#'
#' Puts one shortcut per app on the desktop, named after the tool in Chinese ("KIT ... tool" for
#' kitsUI and for kitJoin, the names in the app headers). Double-clicking
#' one starts that app with this R and opens it in the browser; no RStudio is needed. A black
#' console window stays open while the app runs: closing it stops the app.
#'
#' A third shortcut ("KIT tools update", in Chinese) installs the newest kitverse, then updates
#' every package to its newest version (`kitverse_update(all = TRUE)`) and remakes the shortcuts.
#' It waits for Enter at the end so the result can be read. Close the apps before updating.
#'
#' Run it again after installing a new version of R, so the shortcuts use the new R. The
#' installers (`windows/install.ps1` and `unix/install.sh` in the kitverse repository) and
#' `install.R` call it at the end.
#'
#' Windows makes `.lnk` shortcuts; macOS makes `.command` files, which open in Terminal; Ubuntu
#' (and other Linux desktops) makes `.desktop` launchers on the desktop and in the application
#' menu, which run in a terminal (on the Ubuntu desktop, right-click one and choose "Allow
#' Launching" the first time). Other systems get a message on how to start the apps.
#'
#' @param dir The folder for the shortcuts. `NULL` (default) is the desktop.
#' @return The paths of the shortcuts made (invisibly); an empty vector when none were made.
#' @examples
#' if (interactive()) kitverse_shortcuts()
#' @export
kitverse_shortcuts <- function(dir = NULL) {
  if (.Platform$OS.type != "windows") {
    sys <- Sys.info()[["sysname"]]
    made <- switch(sys,
      Darwin = ktv_shortcuts_mac(ktv_shortcut_apps(), ktv_rscript(), dir),
      Linux = ktv_shortcuts_linux(ktv_shortcut_apps(), ktv_rscript(), dir),
      NULL
    )
    if (is.null(made)) {
      ktv_say("Desktop shortcuts are not made on ", sys, ". Start the apps in R with ",
              "kitsUI::run_kitsui() or kitJoin::run_kitjoin().")
      return(invisible(character(0)))
    }
    # 原文：✔ 
    for (f in made) ktv_say("\u2714 ", f)
    return(invisible(made))
  }
  out <- ktv_run_ps(ktv_shortcut_ps(ktv_shortcut_apps(), rscript = ktv_rscript(), dir = dir))
  made <- out[file.exists(out)]
  apps <- ktv_shortcut_apps()
  d <- if (is.null(dir)) ktv_windows_desktop() else dir
  if (is.null(attr(out, "status")) && length(made) == length(apps)) {
    # All .lnk made: remove .cmd launchers left by an earlier run (two icons with the same name)
    for (a in apps) unlink(file.path(d, paste0(a$name, ".cmd")))
  }
  if (!is.null(attr(out, "status")) || length(made) < length(apps)) {
    # 原文：✖ Could not make the desktop shortcuts: 
    ktv_say("\u2716 Could not make the desktop shortcuts: ", paste(out, collapse = " "))
    # Lab computers can block PowerShell scripts or COM (Constrained Language Mode): put plain
    # .cmd launchers on the desktop instead, written by R itself
    # Only for the apps without a .lnk, so no app gets two icons
    have_lnk <- vapply(apps, function(a) file.exists(file.path(d, paste0(a$name, ".lnk"))), logical(1))
    made_cmd <- ktv_shortcuts_cmd(apps[!have_lnk], rscript = ktv_rscript(), dir = dir)
    made <- c(made, made_cmd)
    if (length(made_cmd) == 0) {
      if (length(made) == 0) return(invisible(character(0)))
      for (f in made) ktv_say("\u2714 ", f)
      return(invisible(made))
    }
    # 原文：沒有建出 .lnk 捷徑，改在桌面放了 .cmd 啟動檔（雙擊一樣可以開）
    ktv_say("\u6c92\u6709\u5efa\u51fa .lnk \u6377\u5f91\uff0c\u6539\u5728\u684c\u9762\u653e\u4e86 .cmd \u555f\u52d5\u6a94\uff08\u96d9\u64ca\u4e00\u6a23\u53ef\u4ee5\u958b\uff09")
    # 原文：如果雙擊後顯示「已被群組原則封鎖」，請打開 R 輸入 kitsUI::run_kitsui() 或 kitJoin::run_kitjoin()
    ktv_say("   \u5982\u679c\u96d9\u64ca\u5f8c\u986f\u793a\u300c\u5df2\u88ab\u7fa4\u7d44\u539f\u5247\u5c01\u9396\u300d\uff0c\u8acb\u6253\u958b R \u8f38\u5165 kitsUI::run_kitsui() \u6216 kitJoin::run_kitjoin()")
  }
  # 原文：✔ 
  for (f in made) ktv_say("\u2714 ", f)
  invisible(made)
}

#' The window an app runs in: black on Windows, the Terminal window on macOS and Linux
#' @noRd
ktv_app_window <- function(windows = .Platform$OS.type == "windows") {
  # 原文：黑色視窗 | 終端機視窗
  if (windows) "\u9ed1\u8272\u8996\u7a97" else "\u7d42\u7aef\u6a5f\u8996\u7a97"
}

#' The shortcuts: file name (Chinese), the R code Rscript runs, the tooltip
#' @noRd
ktv_shortcut_apps <- function(windows = .Platform$OS.type == "windows") {
  window <- ktv_app_window(windows)
  # 原文：雙擊開啟；關掉 | 就會關閉 app
  app_tip <- paste0("\u96d9\u64ca\u958b\u555f\uff1b\u95dc\u6389", window, "\u5c31\u6703\u95dc\u9589 app")
  list(
    # 原文：KIT 量尺建構工具
    list(name = "KIT \u91cf\u5c3a\u5efa\u69cb\u5de5\u5177", expr = "kitsUI::run_kitsui()",
         tip = paste0("kitsUI: ", app_tip)),
    # 原文：KIT 資料處理工具
    list(name = "KIT \u8cc7\u6599\u8655\u7406\u5de5\u5177", expr = "kitJoin::run_kitjoin()",
         tip = paste0("kitJoin: ", app_tip)),
    # 原文：KIT 工具更新
    list(name = "KIT \u5de5\u5177\u66f4\u65b0", expr = "kitverse:::ktv_shortcut_update()",
         # 原文：雙擊更新 KIT 的套件（請先關掉所有 app 的 | ）
         tip = paste0("\u96d9\u64ca\u66f4\u65b0 KIT \u7684\u5957\u4ef6\uff08\u8acb\u5148\u95dc\u6389\u6240\u6709 app \u7684", window, "\uff09")),
    # 原文：KIT 工具解除安裝
    list(name = "KIT \u5de5\u5177\u89e3\u9664\u5b89\u88dd", expr = "kitverse:::ktv_shortcut_uninstall()",
         # 原文：雙擊解除安裝 KIT 工具與 AI 連線（不會刪到你的研究資料，請先關掉所有 app 的 | ）
         tip = paste0("\u96d9\u64ca\u89e3\u9664\u5b89\u88dd KIT \u5de5\u5177\u8207 AI \u9023\u7dda\uff08\u4e0d\u6703\u522a\u5230\u4f60\u7684\u7814\u7a76\u8cc7\u6599\uff0c\u8acb\u5148\u95dc\u6389\u6240\u6709 app \u7684", window, "\uff09"))
  )
}

#' What the update shortcut runs
#'
#' kitverse is loaded in this R, and its files are replaced when it is updated: calling a kitverse
#' function that is not loaded yet would then fail ("R_decompress1"). So this keeps what it needs
#' first, installs kitverse in another R (ktv_install()), and runs the rest with the new kitverse in
#' a new R. Waits for Enter at the end, so the window stays open until the result is read.
#' @noRd
ktv_shortcut_update <- function() {
  # Step 1 may replace kitverse on disk: load all its functions first, so this keeps running
  ktv_load_all()
  say <- ktv_say
  rscript <- ktv_rscript()
  wait <- function() invisible(readLines(file("stdin"), n = 1))
  # A proxy that does not answer: before anything goes online. The R started for step 2 inherits
  # the result (and does not check again)
  proxy_note <- ktv_check_proxy()
  # R 太舊時，套件庫沒有給它的安裝檔，更新會需要編譯（要 Rtools）：先請學員換新的 R
  rel <- ktv_r_releases()
  if (!is.null(rel) && !ktv_r_supported(getRversion(), rel[["oldrel"]])) {
    # 原文：這台電腦的 R（ | ）太舊了，KIT 的套件已經不提供它用的安裝檔。
    say("\u9019\u53f0\u96fb\u8166\u7684 R\uff08", as.character(getRversion()), "\uff09\u592a\u820a\u4e86\uff0cKIT \u7684\u5957\u4ef6\u5df2\u7d93\u4e0d\u63d0\u4f9b\u5b83\u7528\u7684\u5b89\u88dd\u6a94\u3002")
    line <- ktv_install_line()
    # 原文：請重新執行一次安裝： | ，貼上這一行，按 Enter：
    say("\u8acb\u91cd\u65b0\u57f7\u884c\u4e00\u6b21\u5b89\u88dd\uff1a", line$where, "\uff0c\u8cbc\u4e0a\u9019\u4e00\u884c\uff0c\u6309 Enter\uff1a")
    say("")
    say("  ", line$command)
    say("")
    # 原文：它會另外裝新版的 R（舊的不會刪除）、裝好 KIT 的套件，桌面捷徑也會改用新的 R。
    say("\u5b83\u6703\u53e6\u5916\u88dd\u65b0\u7248\u7684 R\uff08\u820a\u7684\u4e0d\u6703\u522a\u9664\uff09\u3001\u88dd\u597d KIT \u7684\u5957\u4ef6\uff0c\u684c\u9762\u6377\u5f91\u4e5f\u6703\u6539\u7528\u65b0\u7684 R\u3002")
    # 原文：按 Enter 關閉這個視窗。
    say("\u6309 Enter \u95dc\u9589\u9019\u500b\u8996\u7a97\u3002")
    return(wait())
  }
  # 原文：== KIT 工具更新（請先關掉所有 KIT app 的 | ）
  say("== KIT \u5de5\u5177\u66f4\u65b0\uff08\u8acb\u5148\u95dc\u6389\u6240\u6709 KIT app \u7684", ktv_app_window(), "\uff09")
  # 原文：== 1/2 更新 kitverse
  say("== 1/2 \u66f4\u65b0 kitverse")
  repos <- kitverse_repos()
  have <- ktv_installed_version("kitverse")
  latest <- ktv_repo_version("kitverse", repos)
  # kitverse from the KIT release on GitHub first (r-universe can lag by hours), so step 2 runs the
  # new kitverse and one click updates everything; from r-universe when it has a newer one, or
  # when the release could not be installed. Never an older one than the one installed
  release <- kitverse_release()
  in_release <- if (!is.null(release) && "kitverse" %in% release$pkg) {
    release$version[release$pkg == "kitverse"]
  } else NA_character_
  newer <- function(a, b) !is.na(a) && (is.na(b) || package_version(a) > package_version(b))
  if (!is.na(in_release) && !newer(latest, in_release) && newer(in_release, have)) {
    ktv_bundle_install("kitverse", release, lib = ktv_user_library(), cran = repos[["CRAN"]])
    now <- ktv_installed_version("kitverse")
    if (newer(in_release, now) && newer(latest, now)) {
      ktv_install("kitverse", lib = ktv_user_library(), repos = repos)
    }
  } else if (newer(latest, have)) {
    ktv_install("kitverse", lib = ktv_user_library(), repos = repos)
  } else {
    # 原文： 已經是最新版
    say("   kitverse ", have, " \u5df2\u7d93\u662f\u6700\u65b0\u7248")
  }
  # 原文：== 2/2 更新其他套件、重建桌面捷徑
  say("== 2/2 \u66f4\u65b0\u5176\u4ed6\u5957\u4ef6\u3001\u91cd\u5efa\u684c\u9762\u6377\u5f91")
  # When a package did not update, the other R ends with status 1, so this does not say it is done
  status <- system2(rscript, c("-e", shQuote(paste(
    "res <- kitverse::kitverse_update(all = TRUE);",
    "if ('kitverse_shortcuts' %in% getNamespaceExports('kitverse')) kitverse::kitverse_shortcuts();",
    "if (identical(attr(res, 'complete'), FALSE)) quit(status = 1)"))))
  say("")
  if (identical(status, 0L)) {
    # 原文：更新完成。
    say("\u66f4\u65b0\u5b8c\u6210\u3002")
  } else {
    # 原文：更新沒有完成：請把這個視窗截圖給助教。
    say("\u66f4\u65b0\u6c92\u6709\u5b8c\u6210\uff1a\u8acb\u628a\u9019\u500b\u8996\u7a97\u622a\u5716\u7d66\u52a9\u6559\u3002")
    if (nzchar(proxy_note)) say(proxy_note)
  }
  # 原文：按 Enter 關閉這個視窗。
  say("\u6309 Enter \u95dc\u9589\u9019\u500b\u8996\u7a97\u3002")
  wait()
}

#' KIT packages removed by kitverse_uninstall()
#' @noRd
ktv_uninstall_packages <- function() {
  c("kitmcp", "kitverse", "kitsUI", "kitJoin", "kits", "kitDesign")
}

#' Remove the KIT desktop shortcuts (and Linux application menu launchers)
#' @noRd
ktv_remove_shortcuts_ps <- function(apps = ktv_shortcut_apps(windows = TRUE), dir = NULL) {
  q <- function(x) paste0("'", gsub("'", "''", x, fixed = TRUE), "'")
  win <- function(x) gsub("/", "\\", x, fixed = TRUE)
  folder <- if (is.null(dir)) "[Environment]::GetFolderPath('Desktop')" else q(win(dir))
  one <- function(a) {
    c(
      sprintf("$p = Join-Path $dir %s", q(paste0(a$name, ".lnk"))),
      "if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force; $p }"
    )
  }
  c(
    "$ErrorActionPreference = 'Stop'",
    "try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}",
    sprintf("$dir = %s", folder),
    "if (Test-Path $dir) {",
    unlist(lapply(apps, one)),
    "}"
  )
}

#' Remove desktop shortcuts created by kitverse_shortcuts()
#' @noRd
ktv_remove_shortcuts <- function(dir = NULL) {
  if (.Platform$OS.type == "windows") {
    out <- ktv_run_ps(ktv_remove_shortcuts_ps(ktv_shortcut_apps(windows = TRUE), dir = dir))
    out <- out[nzchar(trimws(out)) & !grepl("^\\s*(At line|\\+|Exception)", out)]
    # The .cmd launchers made when .lnk files could not be
    d <- if (is.null(dir)) ktv_windows_desktop() else dir
    for (a in ktv_shortcut_apps(windows = TRUE)) {
      p <- file.path(d, paste0(a$name, ".cmd"))
      if (file.exists(p) && unlink(p) == 0L) out <- c(out, p)
    }
    return(invisible(out))
  }
  sys <- Sys.info()[["sysname"]]
  removed <- character(0)
  if (identical(sys, "Darwin")) {
    d <- if (is.null(dir)) file.path(path.expand("~"), "Desktop") else dir
    for (a in ktv_shortcut_apps(windows = FALSE)) {
      p <- file.path(d, paste0(a$name, ".command"))
      if (file.exists(p) && unlink(p) == 0L) removed <- c(removed, p)
    }
  } else if (identical(sys, "Linux")) {
    d <- if (is.null(dir)) ktv_linux_desktop() else dir
    menu <- file.path(Sys.getenv("XDG_DATA_HOME", file.path(path.expand("~"), ".local", "share")),
                      "applications")
    ids <- c("kit-kitsui", "kit-kitjoin", "kit-update", "kit-uninstall")
    for (folder in unique(c(d, menu))) {
      for (id in ids) {
        p <- file.path(folder, paste0(id, ".desktop"))
        if (file.exists(p) && unlink(p) == 0L) removed <- c(removed, p)
      }
    }
  }
  invisible(removed)
}

#' Uninstall kitverse, KIT packages, AI MCP registrations, and desktop shortcuts
#'
#' Cleanly removes KIT tools without touching any research data or R itself:
#' (1) unregisters `kitmcp` from all detected AI tools and removes its rule blocks,
#' (2) removes the KIT R packages (`kitmcp`, `kitverse`, `kitsUI`, `kitJoin`, `kits`, `kitDesign`),
#' and (3) removes the desktop shortcuts created by [kitverse_shortcuts()].
#'
#' @param confirm If `TRUE`, asks the user to type `y` before uninstalling.
#' @param remove_shortcuts If `TRUE`, also removes desktop shortcuts.
#' @param shortcut_dir Optional directory for shortcuts (`NULL` = desktop).
#' @return A list summarizing what was removed (invisibly).
#' @export
kitverse_uninstall <- function(confirm = interactive(),
                               remove_shortcuts = TRUE,
                               shortcut_dir = NULL) {
  ktv_load_all()
  say <- ktv_say
  rscript <- ktv_rscript()
  pkgs <- ktv_uninstall_packages()

  # 原文：== KIT 工具解除安裝（完全不會刪到你的研究資料，也不會移除 R 本身）
  say("== KIT \u5de5\u5177\u89e3\u9664\u5b89\u88dd\uff08\u5b8c\u5168\u4e0d\u6703\u522a\u5230\u4f60\u7684\u7814\u7a76\u8cc7\u6599\uff0c\u4e5f\u4e0d\u6703\u79fb\u9664 R \u672c\u8eab\uff09")
  say("   1. \u89e3\u9664\u6240\u6709 AI \u5de5\u5177\u7684 kitmcp \u9023\u7dda\u8207\u898f\u5247")
  say("   2. \u79fb\u9664 kitverse \u7cfb\u5217 R \u5957\u4ef6\uff08", paste(pkgs, collapse = ", "), "\uff09")
  if (isTRUE(remove_shortcuts)) {
    say("   3. \u79fb\u9664\u684c\u9762\u4e0a\u7684 KIT \u6377\u5f91")
  }
  say("")

  if (isTRUE(confirm)) {
    say("\u8acb\u78ba\u8a8d\u5df2\u5148\u95dc\u6389\u6240\u6709 KIT app \u7684", ktv_app_window(), "\u3002")
    prompt_txt <- "\u78ba\u5b9a\u8981\u89e3\u9664\u5b89\u88dd\u55ce\uff1f\u8acb\u8f38\u5165 y \u5f8c\u6309 Enter\uff08\u76f4\u63a5\u6309 Enter \u53d6\u6d88\uff09\uff1a"
    ans <- tryCatch({
      raw_ans <- if (interactive()) readline(prompt_txt) else { cat(prompt_txt); readLines(file("stdin"), n = 1) }
      trimws(tolower(if (length(raw_ans) > 0L) raw_ans[1L] else ""))
    }, error = function(e) "")
    if (!identical(ans, "y") && !identical(ans, "yes")) {
      say("\u5df2\u53d6\u6d88\u89e3\u9664\u5b89\u88dd\u3002")
      return(invisible(list(status = "cancelled")))
    }
  }

  # 1/3 Unregister kitmcp from all AI tools and rules
  say("== 1/3 \u89e3\u9664 AI \u5de5\u5177\u7684 kitmcp \u9023\u7dda\u8207\u898f\u5247")
  unreg_clients <- character(0)
  tryCatch({
    if (requireNamespace("kitmcp", quietly = TRUE) &&
        "kit_mcp_unregister" %in% getNamespaceExports("kitmcp")) {
      u <- kitmcp::kit_mcp_unregister(clients = "all", remove_rules = TRUE)
      unreg_clients <- u$unregistered
      if (length(unreg_clients) > 0L) {
        say("   \u2714 \u5df2\u89e3\u9664\u9023\u7dda\uff1a", paste(unreg_clients, collapse = ", "))
      } else {
        say("   \u2714 \u672a\u5075\u6e2c\u5230\u5df2\u9023\u7dda\u7684 AI \u5de5\u5177")
      }
    } else {
      say("   \u2714 \u672a\u5b89\u88dd kitmcp\uff0c\u7565\u904e")
    }
  }, error = function(e) {
    say("   ! \u89e3\u9664 AI \u9023\u7dda\u6642\u767c\u751f\u8b66\u793a\uff1a", conditionMessage(e))
  })

  # 2/3 Remove KIT R packages in a fresh child Rscript process (avoids Windows DLL lock on loaded packages)
  say("== 2/3 \u79fb\u9664 kitverse \u7cfb\u5217 R \u5957\u4ef6")
  cur_libs <- normalizePath(.libPaths(), winslash = "/", mustWork = FALSE)
  rm_expr <- sprintf(
    paste0(".libPaths(unique(c(%s, .libPaths()))); pkgs <- %s; done <- character(0); left <- character(0); ",
           "for (p in pkgs) for (lb in .libPaths()) if (dir.exists(file.path(lb, p))) { ",
           "if (file.access(lb, 2L) == 0L) { try(utils::remove.packages(p, lib = lb), silent = TRUE) }; ",
           "if (dir.exists(file.path(lb, p))) left <- c(left, paste0(p, ' (', lb, ')')) else done <- c(done, p) }; ",
           "cat(paste(unique(done), collapse = ',')); if (length(left)) cat('\\nNOT REMOVED: ', paste(left, collapse = '; '))"),
    paste(deparse(cur_libs, width.cutoff = 500L), collapse = ""),
    paste(deparse(pkgs, width.cutoff = 500L), collapse = "")
  )
  rm_out <- tryCatch(
    suppressWarnings(system2(rscript, c("--vanilla", "--slave", "-e", shQuote(rm_expr)), stdout = TRUE, stderr = TRUE)),
    error = function(e) character(0)
  )
  rm_left <- sub("^NOT REMOVED: *", "", grep("^NOT REMOVED", rm_out, value = TRUE))
  rm_out <- rm_out[!grepl("^NOT REMOVED", rm_out)]
  if (length(rm_left) > 0L) {
    # 原文：✖ 這些套件在沒有寫入權限的套件庫裡，沒有移除（可請電腦管理者移除）：
    say("   \u2716 \u9019\u4e9b\u5957\u4ef6\u5728\u6c92\u6709\u5beb\u5165\u6b0a\u9650\u7684\u5957\u4ef6\u5eab\u88e1\uff0c\u6c92\u6709\u79fb\u9664\uff08\u53ef\u8acb\u96fb\u8166\u7ba1\u7406\u8005\u79fb\u9664\uff09\uff1a", paste(rm_left, collapse = "; "))
  }
  if (length(rm_out) > 0L && nzchar(trimws(paste(rm_out, collapse = "")))) {
    say("   \u2714 \u5df2\u79fb\u9664\u5957\u4ef6\uff1a", paste(rm_out, collapse = " "))
  } else {
    say("   \u2714 \u76ee\u524d\u6c92\u6709\u9700\u8981\u79fb\u9664\u7684 KIT \u5957\u4ef6")
  }

  # 3/3 Remove desktop shortcuts
  removed_sc <- character(0)
  if (isTRUE(remove_shortcuts)) {
    say("== 3/3 \u79fb\u9664\u684c\u9762 KIT \u6377\u5f91")
    removed_sc <- ktv_remove_shortcuts(dir = shortcut_dir)
    if (length(removed_sc) > 0L) {
      say("   \u2714 \u5df2\u79fb\u9664 ", length(removed_sc), " \u500b\u6377\u5f91")
    } else {
      say("   \u2714 \u684c\u9762\u4e0a\u5df2\u7121 KIT \u6377\u5f91")
    }
  }

  say("")
  say("\u2714 \u89e3\u9664\u5b89\u88dd\u5b8c\u6210\uff08\u4f60\u7684\u7814\u7a76\u8cc7\u6599\u8207 R \u672c\u8eab\u90fd\u6c92\u6709\u88ab\u522a\u9664\uff09\u3002")
  invisible(list(
    status = "ok",
    unregistered = unreg_clients,
    packages_attempted = pkgs,
    shortcuts_removed = removed_sc
  ))
}

#' What the uninstall shortcut runs (asks for confirmation, then waits for Enter)
#' @noRd
ktv_shortcut_uninstall <- function() {
  ktv_load_all()
  say <- ktv_say
  wait <- function() invisible(readLines(file("stdin"), n = 1))
  kitverse_uninstall(confirm = TRUE, remove_shortcuts = TRUE)
  say("\u6309 Enter \u95dc\u9589\u9019\u500b\u8996\u7a97\u3002")
  wait()
}

#' The one-line installer for this system: where to paste it, and the line
#' @noRd
ktv_install_line <- function(sysname = Sys.info()[["sysname"]]) {
  base <- "https://raw.githubusercontent.com/jiewenTsai/kitverse/main"
  if (identical(sysname, "Windows")) {
    # 原文：按 Win+X 打開「終端機」或「Windows PowerShell」
    return(list(where = "\u6309 Win+X \u6253\u958b\u300c\u7d42\u7aef\u6a5f\u300d\u6216\u300cWindows PowerShell\u300d",
                command = paste0("irm ", base, "/windows/install.ps1 | iex")))
  }
  # 原文：打開「終端機」（Command+空白鍵，輸入 Terminal）
  list(where = if (identical(sysname, "Darwin")) "\u6253\u958b\u300c\u7d42\u7aef\u6a5f\u300d\uff08Command+\u7a7a\u767d\u9375\uff0c\u8f38\u5165 Terminal\uff09" else
         # 原文：打開「終端機」（Ctrl+Alt+T）
         "\u6253\u958b\u300c\u7d42\u7aef\u6a5f\u300d\uff08Ctrl+Alt+T\uff09",
       # Ubuntu 預設沒有 curl，有 wget
       command = if (identical(sysname, "Darwin")) paste0("curl -fsSL ", base, "/unix/install.sh | bash") else
         paste0("wget -qO- ", base, "/unix/install.sh | bash"))
}

#' A path in single quotes for a shell script
#' @noRd
ktv_sh_quote <- function(x) paste0("'", gsub("'", "'\\''", x, fixed = TRUE), "'")

#' macOS: one .command file per shortcut on the desktop (double-click opens it in Terminal)
#' @return The paths made.
#' @noRd
ktv_shortcuts_mac <- function(apps, rscript, dir = NULL) {
  if (is.null(dir)) dir <- file.path(path.expand("~"), "Desktop")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  vapply(apps, function(a) {
    path <- file.path(dir, paste0(a$name, ".command"))
    writeLines(enc2utf8(ktv_shortcut_sh(a, rscript)), path, useBytes = TRUE)
    Sys.chmod(path, "755")
    path
  }, character(1))
}

#' The shell script of a macOS .command file
#' @noRd
ktv_shortcut_sh <- function(a, rscript) {
  c("#!/bin/bash",
    paste0("# ", a$tip),
    "cd \"$HOME\"",
    paste(ktv_sh_quote(rscript), "-e", ktv_sh_quote(a$expr)))
}

#' Linux: one .desktop launcher per shortcut, on the desktop and in the application menu
#' @return The paths on the desktop (or in `dir`).
#' @noRd
ktv_shortcuts_linux <- function(apps, rscript, dir = NULL) {
  if (is.null(dir)) dir <- ktv_linux_desktop()
  menu <- file.path(Sys.getenv("XDG_DATA_HOME", file.path(path.expand("~"), ".local", "share")),
                    "applications")
  dirs <- unique(c(dir, menu))
  for (d in dirs) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  ids <- c("kit-kitsui", "kit-kitjoin", "kit-update", "kit-uninstall")
  made <- character(0)
  for (i in seq_along(apps)) {
    lines <- ktv_shortcut_desktop(apps[[i]], rscript)
    for (d in dirs) {
      path <- file.path(d, paste0(ids[i], ".desktop"))
      writeLines(enc2utf8(lines), path, useBytes = TRUE)
      Sys.chmod(path, "755")
      # GNOME 的桌面：信任這個啟動器（否則要先按右鍵「允許啟動」）
      if (d == dir && nzchar(Sys.which("gio"))) {
        suppressWarnings(system2("gio", c("set", shQuote(path), "metadata::trusted", "true"),
                                 stdout = FALSE, stderr = FALSE))
      }
      if (d == dir) made <- c(made, path)
    }
  }
  made
}

#' The desktop folder on Linux: xdg-user-dir knows a translated name (for example 桌面)
#' @noRd
ktv_linux_desktop <- function() {
  d <- if (nzchar(Sys.which("xdg-user-dir"))) {
    tryCatch(suppressWarnings(system2("xdg-user-dir", "DESKTOP", stdout = TRUE, stderr = FALSE)),
             error = function(e) character(0))
  } else character(0)
  if (length(d) == 1 && nzchar(d) && d != path.expand("~")) d else
    file.path(path.expand("~"), "Desktop")
}

#' The lines of a .desktop launcher (Exec quoted by the Desktop Entry rules)
#' @noRd
ktv_shortcut_desktop <- function(a, rscript) {
  dq <- function(x) paste0("\"", gsub("([\"`$\\\\])", "\\\\\\1", x), "\"")
  c("[Desktop Entry]",
    "Type=Application",
    "Version=1.0",
    paste0("Name=", a$name),
    paste0("Comment=", a$tip),
    paste0("Exec=", dq(rscript), " -e ", dq(a$expr)),
    "Terminal=true",
    "Icon=utilities-terminal",
    "Categories=Education;")
}

#' The PowerShell script that makes the shortcuts and prints each path
#' @param apps [ktv_shortcut_apps()].
#' @param rscript Path of Rscript.exe.
#' @param dir Folder for the shortcuts; `NULL` is the desktop.
#' @noRd
ktv_shortcut_ps <- function(apps, rscript, dir = NULL) {
  q <- function(x) paste0("'", gsub("'", "''", x, fixed = TRUE), "'")   # PowerShell '...'
  win <- function(x) gsub("/", "\\", x, fixed = TRUE)
  rscript <- win(normalizePath(rscript, winslash = "/", mustWork = FALSE))
  icon <- file.path(dirname(rscript), "Rgui.exe")
  folder <- if (is.null(dir)) "[Environment]::GetFolderPath('Desktop')" else q(win(dir))
  # WScript.Shell saves a shortcut only under a name the system code page can write (on an English
  # Windows, Chinese names fail: "Unable to save shortcut"). So it saves under an ASCII name and
  # PowerShell, which handles any name, renames the file.
  one <- function(a) {
    c(
      "$tmp = Join-Path $dir 'kitverse-shortcut.lnk'",
      "$l = $sh.CreateShortcut($tmp)",
      sprintf("$l.TargetPath = %s", q(rscript)),
      sprintf("$l.Arguments = %s", q(sprintf('-e "%s"', ktv_guard_expr(a$expr)))),
      "$l.WorkingDirectory = $env:USERPROFILE",
      sprintf("if (Test-Path %s) { $l.IconLocation = %s }", q(win(icon)), q(paste0(win(icon), ",0"))),
      sprintf("$l.Description = %s", q(a$tip)),
      "$l.Save()",
      sprintf("$final = Join-Path $dir %s", q(paste0(a$name, ".lnk"))),
      "Move-Item -LiteralPath $tmp -Destination $final -Force",
      "$final"
    )
  }
  c("$ErrorActionPreference = 'Stop'",
    # The paths are printed for R to read: UTF-8, whatever the system code page
    "try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}",
    sprintf("$dir = %s", folder),
    "if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }",
    "$sh = New-Object -ComObject WScript.Shell",
    unlist(lapply(apps, one)))
}

#' Write lines as UTF-8 with a BOM (Windows PowerShell 5.1 reads a script without one as ANSI)
#' @noRd
ktv_write_utf8_bom <- function(lines, file) {
  con <- file(file, "wb")
  on.exit(close(con))
  writeBin(as.raw(c(0xef, 0xbb, 0xbf)), con)
  writeBin(charToRaw(enc2utf8(paste0(paste(lines, collapse = "\r\n"), "\r\n"))), con)
}

#' Wrap what a Windows shortcut runs so an error is shown and waits for Enter
#'
#' Without this the console window closes at once when the app cannot start (packages wiped by a
#' lab reset, a half-finished update), and students see only a flash.
#' @noRd
ktv_guard_expr <- function(expr) {
  # 原文：啟動失敗：請重新貼一次安裝指令，或把這個視窗截圖給助教。按 Enter 關閉。
  hint <- "\\u555f\\u52d5\\u5931\\u6557\\uff1a\\u8acb\\u91cd\\u65b0\\u8cbc\\u4e00\\u6b21\\u5b89\\u88dd\\u6307\\u4ee4\\uff0c\\u6216\\u628a\\u9019\\u500b\\u8996\\u7a97\\u622a\\u5716\\u7d66\\u52a9\\u6559\\u3002\\u6309 Enter \\u95dc\\u9589\\u3002"
  sprintf(paste0(
    "tryCatch(%s, error = function(e) { message('\\u2716 ', conditionMessage(e)); ",
    "message('%s'); invisible(readLines(file('stdin'), n = 1)) })"
  ), expr, hint)
}

#' Run PowerShell code without a script file
#'
#' -EncodedCommand is not subject to the execution policy (a lab policy of AllSigned or Restricted
#' overrides -ExecutionPolicy Bypass for -File) and needs no file in the temporary folder.
#' @noRd
ktv_run_ps <- function(lines) {
  code <- paste(lines, collapse = "\r\n")
  b64 <- ktv_base64(iconv(enc2utf8(code), "UTF-8", "UTF-16LE", toRaw = TRUE)[[1]])
  tryCatch(
    suppressWarnings(system2("powershell.exe",
                             c("-NoProfile", "-NonInteractive", "-EncodedCommand", b64),
                             stdout = TRUE, stderr = TRUE)),
    error = function(e) structure(conditionMessage(e), status = 1L)
  )
}

#' Base64 of raw bytes (base R has no encoder)
#' @noRd
ktv_base64 <- function(x) {
  chars <- strsplit("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", "")[[1]]
  n <- length(x)
  if (n == 0) return("")
  pad <- (3 - n %% 3) %% 3
  v <- as.integer(c(x, as.raw(rep(0, pad))))
  m <- matrix(v, nrow = 3)
  idx <- rbind(m[1, ] %/% 4,
               (m[1, ] %% 4) * 16 + m[2, ] %/% 16,
               (m[2, ] %% 16) * 4 + m[3, ] %/% 64,
               m[3, ] %% 64)
  out <- chars[as.vector(idx) + 1]
  if (pad > 0) out[(length(out) - pad + 1):length(out)] <- "="
  paste(out, collapse = "")
}

#' The Windows desktop folder, also when a lab redirects it (H:, a network share, OneDrive)
#' @noRd
ktv_windows_desktop <- function() {
  reg <- tryCatch(
    utils::readRegistry("Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders", hive = "HCU"),
    error = function(e) NULL
  )
  d <- if (is.list(reg) && !is.null(reg$Desktop)) as.character(reg$Desktop) else ""
  for (v in regmatches(d, gregexpr("%[^%]+%", d))[[1]]) {
    d <- sub(v, Sys.getenv(gsub("%", "", v, fixed = TRUE)), d, fixed = TRUE)
  }
  if (!nzchar(d) || !dir.exists(d)) d <- file.path(Sys.getenv("USERPROFILE", path.expand("~")), "Desktop")
  normalizePath(d, winslash = "/", mustWork = FALSE)
}

#' Plain .cmd launchers, for when PowerShell cannot make .lnk shortcuts
#' @noRd
ktv_shortcuts_cmd <- function(apps, rscript, dir = NULL) {
  d <- if (is.null(dir)) ktv_windows_desktop() else dir
  if (!dir.exists(d)) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  rs <- gsub("%", "%%", gsub("/", "\\", normalizePath(rscript, winslash = "/", mustWork = FALSE), fixed = TRUE), fixed = TRUE)
  made <- character(0)
  for (a in apps) {
    p <- file.path(d, paste0(a$name, ".cmd"))
    ok <- tryCatch({
      con <- file(p, "wb")
      writeBin(charToRaw(enc2utf8(paste0(paste(c(
        "@echo off",
        "chcp 65001 >nul",
        sprintf('"%s" -e "%s"', rs, ktv_guard_expr(a$expr)),
        "if errorlevel 1 pause"
      ), collapse = "\r\n"), "\r\n"))), con)
      close(con)
      TRUE
    }, error = function(e) FALSE)
    if (ok && file.exists(p)) made <- c(made, normalizePath(p, winslash = "/", mustWork = FALSE))
  }
  made
}
