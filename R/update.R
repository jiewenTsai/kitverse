# Install missing packages and update packages that are too old
#
# install.packages() installs only missing packages; it does not update one that is installed
# but too old (for example bslib 0.10 has no Brite theme, and kitsUI breaks as soon as it
# opens). This finds what is missing or too old with kitverse_requirements() and installs it
# in a separate R: on Windows a loaded package cannot be overwritten, and the other R has
# nothing loaded.

#' Install missing packages and update packages that are too old
#'
#' Finds the packages kitverse needs that are not installed or older than required
#' ([kitverse_requirements()]) and installs them from [kitverse_repos()]. A newly installed
#' package may need further packages, so this repeats until nothing is missing (at most
#' `rounds` times). The installation runs in a separate R process, so it does not matter what
#' the current R session has loaded.
#'
#' KIT packages older than the current KIT release ([kitverse_release()]) also count as too old.
#' The KIT packages come from that release on GitHub first (r-universe can lag by hours); from
#' r-universe only when it has a newer version, or when the release could not be installed.
#'
#' A freshly installed R has no personal package library yet; this creates it first
#' (`R_LIBS_USER`).
#'
#' @param all `TRUE` to also update packages that have a newer version in the repositories
#'   (not only those that are too old).
#' @param rounds At most how many rounds.
#' @param quiet `TRUE` to hide the installation output.
#' @return The packages installed or updated (invisibly).
#' @examples
#' if (interactive()) kitverse_update()
#' @export
kitverse_update <- function(all = FALSE, rounds = 4, quiet = FALSE) {
  # This R keeps running kitverse while kitverse itself may be updated: load every function now,
  # so a new kitverse on disk cannot break the rest of the update (lazy-load database replaced)
  ktv_load_all()
  started <- Sys.time()
  # A proxy that does not answer: say so, and update without it when the internet can be reached
  # without it. Called by itself (not from the update shortcut, which checked already), the proxy
  # settings of this R are put back afterwards
  if (!nzchar(Sys.getenv("KITVERSE_PROXY_CHECKED"))) {
    old_env <- Sys.getenv(c(KTV_PROXY_VARS, "KITVERSE_PROXY_CHECKED", "KITVERSE_PROXY_NOTE"), unset = NA)
    on.exit(ktv_restore_env(old_env), add = TRUE)
  }
  proxy_note <- ktv_check_proxy()
  lib <- ktv_user_library()
  repos <- kitverse_repos()
  release <- kitverse_release()
  done <- character(0)
  tries <- stats::setNames(integer(0), character(0))
  for (i in seq_len(rounds)) {
    req <- kitverse_requirements()
    # What is still missing or too old, and the KIT packages still older than the release: every
    # round, so a package whose installation failed is tried again
    todo <- union(req$pkg[!req$ok], ktv_behind_release(release))
    if (i == 1) {
      # Packages built by another R for this Mac (for example by Homebrew's R, which shares the
      # personal library): they can crash this R, so they are reinstalled from the binaries
      todo <- union(todo, ktv_foreign_built(req$pkg))
    }
    if (all && i == 1) {
      # Packages with a newer version in the repositories (kitverse itself too). An R without
      # pre-built packages (Homebrew's R on a Mac) would compile every one of them, so it updates
      # only the KIT packages
      old <- ktv_old_packages(repos)
      upd <- if (ktv_source_only_r()) c(KTV_KIT_PKGS, "kitverse") else c(req$pkg, "kitverse")
      todo <- union(todo, intersect(old, upd))
    }
    # At most two tries per package
    todo <- todo[is.na(tries[todo]) | tries[todo] < 2]
    if (length(todo) == 0) break
    again <- intersect(todo, done)
    ktv_say(if (length(again) > 0) "Trying again: " else "Installing or updating ",
            length(todo), " package", if (length(todo) > 1) "s", ": ", paste(todo, collapse = ", "))
    ktv_say("(the first time can take a few minutes; please keep R open)")
    # KIT packages: from the KIT release on GitHub (unless r-universe has a newer one). Only the
    # first try; a package the release did not install is tried from r-universe the next time
    from_github <- ktv_from_release(release, repos, intersect(todo, KTV_KIT_PKGS))
    from_github <- from_github[is.na(tries[from_github])]
    fallback <- intersect(todo, release$pkg)
    fallback <- fallback[!is.na(tries[fallback])]
    # ... but never an older version than the one installed
    skip <- fallback[!vapply(fallback, ktv_repo_is_newer, logical(1), repos = repos)]
    if (length(fallback) > 0) {
      ktv_say("Trying r-universe for: ", paste(fallback, collapse = ", "))
    }
    if (length(skip) > 0) {
      ktv_say("(r-universe has no newer version of ", paste(skip, collapse = ", "), ")")
    }
    # The other packages first (CRAN, r-universe), so the KIT packages from GitHub find the
    # versions they need when they are installed
    rest <- setdiff(todo, c(from_github, skip))
    if (length(rest) > 0) ktv_install(rest, lib = lib, repos = repos, quiet = quiet)
    if (length(from_github) > 0) {
      ktv_say("Installing from the KIT release ", release$tag[1], " on GitHub: ",
              paste(from_github, collapse = ", "))
      ktv_bundle_install(from_github, release, lib = lib, cran = repos[["CRAN"]], quiet = quiet)
    }
    tries[todo] <- ifelse(is.na(tries[todo]), 0L, tries[todo]) + 1L
    done <- union(done, todo)
  }
  out <- ktv_update_result(kitverse_requirements(), release)
  ktv_print_update(out, proxy_note)
  if (nrow(out) == 0 && !identical(Sys.getenv("TESTTHAT"), "true")) {
    tryCatch({
      if (requireNamespace("kitmcp", quietly = TRUE) &&
          "kit_mcp_register" %in% getNamespaceExports("kitmcp")) {
        reg <- kitmcp::kit_mcp_register(clients = "auto")
        if (length(reg$registered) > 0L) {
          ktv_say("AI MCP (kitmcp) synced: ", paste(reg$registered, collapse = ", "))
        }
      }
    }, error = function(e) NULL)
  }
  # AI tools keep the kitmcp servers they started: those still run the code from before the update
  # until the tool is quit completely (servers started since then already run the new code). They
  # are stopped here; Claude starts a new one, with the new code, the next time it needs kitmcp
  if ("kitmcp" %in% done) {
    age <- as.numeric(difftime(Sys.time(), started, units = "secs"))
    tryCatch(ktv_restart_old_mcp(ktv_mcp_servers(older_than = age)), error = function(e) NULL)
  }
  invisible(structure(done, complete = nrow(out) == 0))
}

#' Stop the kitmcp servers that still run the old code, and say what happened
#'
#' `options(kitverse.stop_old_mcp = FALSE)` only lists them. A server that is still there a moment
#' later (another user's, or one the system would not stop) is listed with how to stop it.
#' @return The process ids stopped (invisibly).
#' @noRd
ktv_restart_old_mcp <- function(pids, wait = 1) {
  if (length(pids) == 0) return(invisible(integer(0)))
  if (!isTRUE(getOption("kitverse.stop_old_mcp", TRUE))) {
    ktv_say_old_mcp(pids)
    return(invisible(integer(0)))
  }
  ktv_pskill(pids)
  if (wait > 0) Sys.sleep(wait)
  left <- intersect(pids, ktv_mcp_servers())
  gone <- setdiff(pids, left)
  if (length(gone) > 0) {
    ids <- paste(gone, collapse = ", ")
    # 原文：已關掉 N 個還在用更新前版本的 kitmcp 伺服器（PID：…）。AI 工具下次用到 kitmcp 時會自動開新的；如果顯示 kitmcp 斷線，請完全結束 AI 工具再重新開啟。
    ktv_say("\u2714 \u5df2\u95dc\u6389 ", length(gone), " \u500b\u9084\u5728\u7528\u66f4\u65b0\u524d\u7248\u672c\u7684 kitmcp \u4f3a\u670d\u5668\uff08PID\uff1a", ids, "\uff09\u3002",
            "AI \u5de5\u5177\u4e0b\u6b21\u7528\u5230 kitmcp \u6642\u6703\u81ea\u52d5\u958b\u65b0\u7684\uff1b\u5982\u679c\u986f\u793a kitmcp \u65b7\u7dda\uff0c\u8acb\u5b8c\u5168\u7d50\u675f AI \u5de5\u5177\u518d\u91cd\u65b0\u958b\u555f\u3002")
    ktv_say("  (Stopped ", length(gone), " kitmcp server", if (length(gone) > 1) "s", " running the code from before the update: ",
            "the AI tools start new ones when they next need kitmcp.)")
  }
  ktv_say_old_mcp(left)
  invisible(gone)
}

#' Stop processes (a seam for the tests)
#' @noRd
ktv_pskill <- function(pids) {
  tryCatch(suppressWarnings(tools::pskill(pids)), error = function(e) rep(FALSE, length(pids)))
}

#' Process ids of the kitmcp servers running on this computer (not this R)
#'
#' Only servers that have run for at least `older_than` seconds: those started before the update
#' still run the old code, those started since run the new one. integer(0) when there are none or
#' they cannot be listed (a lab policy blocking PowerShell).
#' @noRd
ktv_mcp_servers <- function(older_than = 0, sysname = Sys.info()[["sysname"]]) {
  out <- if (identical(sysname, "Windows")) {
    ktv_run_ps(c(
      "Get-CimInstance Win32_Process -Filter \"Name='Rscript.exe'\" |",
      "  Where-Object { $_.CommandLine -like '*kit_mcp_serve*' } |",
      "  ForEach-Object { '{0} {1}' -f $_.ProcessId, [int]((Get-Date) - $_.CreationDate).TotalSeconds }"
    ))
  } else {
    lines <- ktv_ps_lines()
    lines <- trimws(lines[grepl("kit_mcp_serve", lines, fixed = TRUE)])
    # "pid etime args": etime is [[dd-]hh:]mm:ss
    parts <- strsplit(lines, "\\s+")
    vapply(parts, function(p) paste(p[1], ktv_etime_seconds(p[2])), character(1))
  }
  ktv_parse_servers(out, older_than = older_than)
}

#' Every process as "pid etime args" (Unix); character(0) when ps cannot run
#' @noRd
ktv_ps_lines <- function() {
  tryCatch(suppressWarnings(system2("ps", c("-axo", "pid=,etime=,args="), stdout = TRUE, stderr = FALSE)),
           error = function(e) character(0))
}

#' Seconds in a ps elapsed time ([[dd-]hh:]mm:ss); NA when it is not one
#' @noRd
ktv_etime_seconds <- function(x) {
  if (is.na(x) || !grepl("^([0-9]+-)?([0-9]+:){1,2}[0-9]+$", x)) return(NA_real_)
  days <- if (grepl("-", x, fixed = TRUE)) as.numeric(sub("-.*$", "", x)) else 0
  hms <- rev(as.numeric(strsplit(sub("^[0-9]+-", "", x), ":", fixed = TRUE)[[1]]))
  days * 86400 + sum(hms * c(1, 60, 3600)[seq_along(hms)])
}

#' The servers in command output (lines "pid seconds"): process ids old enough, without this R
#' @noRd
ktv_parse_servers <- function(lines, older_than = 0, self = Sys.getpid()) {
  lines <- trimws(as.character(lines))
  lines <- lines[grepl("^[0-9]+ [0-9]+$", lines)]
  if (length(lines) == 0) return(integer(0))
  pid <- as.integer(sub(" .*$", "", lines))
  age <- as.numeric(sub("^[0-9]+ ", "", lines))
  keep <- !is.na(pid) & !is.na(age) & age >= older_than & pid != self
  sort(unique(pid[keep]))
}

#' Tell the user which kitmcp servers still run the old code, and how to restart them
#' @noRd
ktv_say_old_mcp <- function(pids) {
  if (length(pids) == 0) return(invisible(FALSE))
  ids <- paste(pids, collapse = ", ")
  # 原文：還有 N 個 kitmcp 伺服器在用更新前的版本執行（PID：…）。請完全結束 Claude、Gemini、Cursor 等 AI 工具再重新開啟（Claude 要從系統匣按 Quit）；關不掉的話，在 R 執行：
  ktv_say("\u26a0 \u9084\u6709 ", length(pids), " \u500b kitmcp \u4f3a\u670d\u5668\u5728\u7528\u66f4\u65b0\u524d\u7684\u7248\u672c\u57f7\u884c\uff08PID\uff1a", ids, "\uff09\u3002",
          "\u8acb\u5b8c\u5168\u7d50\u675f Claude\u3001Gemini\u3001Cursor \u7b49 AI \u5de5\u5177\u518d\u91cd\u65b0\u958b\u555f\uff08Claude \u8981\u5f9e\u7cfb\u7d71\u5323\u6309 Quit\uff09\uff1b",
          "\u95dc\u4e0d\u6389\u7684\u8a71\uff0c\u5728 R \u57f7\u884c\uff1a")
  ktv_say("  tools::pskill(c(", ids, "))")
  ktv_say("  (", length(pids), " kitmcp server", if (length(pids) > 1) "s", " still run the code from before the update: ",
          "quit the AI tools completely and start them again.)")
  invisible(TRUE)
}

#' What is still not right after an update: one row per package (pkg, have, want, why)
#' @noRd
ktv_update_result <- function(req, release, lib.loc = NULL) {
  bad <- req[!req$ok, , drop = FALSE]
  out <- data.frame(pkg = bad$pkg, have = bad$have, want = bad$min, why = bad$why,
                    stringsAsFactors = FALSE)
  behind <- setdiff(ktv_behind_release(release, lib.loc), out$pkg)
  if (length(behind) > 0) {
    rel <- release[match(behind, release$pkg), , drop = FALSE]
    have <- vapply(behind, ktv_installed_version, character(1), lib.loc = lib.loc)
    why <- paste0(ifelse(is.na(have), "not installed", unname(have)), "; the KIT release ",
                  rel$tag, " has ", rel$version)
    out <- rbind(out, data.frame(pkg = behind, have = unname(have), want = rel$version, why = why,
                                 stringsAsFactors = FALSE))
  }
  out
}

#' Print the end of an update: all good, or which packages did not update and what to do
#' @noRd
ktv_print_update <- function(out, proxy_note = "") {
  if (nrow(out) == 0) {
    ktv_say("\u2714 All packages are installed and up to date.")
    # The installer and the update shortcut (Rscript) check the computer themselves
    if (interactive()) ktv_say("Next: kitverse::kitverse_check()")
    return(invisible(TRUE))
  }
  ktv_say("\u2716 ", nrow(out), " package", if (nrow(out) > 1) "s", " did not update:")
  for (i in seq_len(nrow(out))) ktv_say("  ", out$pkg[i], ": ", out$why[i])
  if (nzchar(proxy_note)) ktv_say(proxy_note)
  # 原文：請關掉所有 KIT app 的 | ，再更新一次（按「KIT 工具更新」，或執行 kitverse::kitverse_update()）。
  ktv_say("\u8acb\u95dc\u6389\u6240\u6709 KIT app \u7684", ktv_app_window(), "\uff0c\u518d\u66f4\u65b0\u4e00\u6b21\uff08\u6309\u300cKIT \u5de5\u5177\u66f4\u65b0\u300d\uff0c\u6216\u57f7\u884c kitverse::kitverse_update()\uff09\u3002")
  # 原文：還是不行的話，請把這個視窗截圖給助教。
  ktv_say("\u9084\u662f\u4e0d\u884c\u7684\u8a71\uff0c\u8acb\u628a\u9019\u500b\u8996\u7a97\u622a\u5716\u7d66\u52a9\u6559\u3002")
  invisible(FALSE)
}

#' Load every function of kitverse into memory
#'
#' An R that runs kitverse while a new kitverse is installed reads the rest of its functions from
#' the new files, and fails ("lazy-load database is corrupt"). Loading them all first avoids it.
#' @noRd
ktv_load_all <- function() {
  ns <- asNamespace("kitverse")
  for (f in ls(ns, all.names = TRUE)) invisible(get(f, envir = ns))
  invisible(TRUE)
}

#' The personal package library: create it if needed and put it first on the library path
#' @noRd
ktv_user_library <- function() {
  lib <- Sys.getenv("R_LIBS_USER")
  if (!nzchar(lib)) return(.libPaths()[1])
  lib <- path.expand(strsplit(lib, .Platform$path.sep, fixed = TRUE)[[1]][1])
  dir.create(lib, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(lib) || file.access(lib, 2) != 0) return(.libPaths()[1])
  .libPaths(c(lib, .libPaths()))
  lib
}

#' Run install.packages() in a separate R
#' @noRd
ktv_install <- function(pkgs, lib, repos, quiet = FALSE) {
  script <- tempfile("kitverse-install-", fileext = ".R")
  on.exit(unlink(script), add = TRUE)
  writeLines(c(
    # Posit Package Manager picks the binary for this R version from the user agent
    'options(HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(), paste(getRversion(), R.version[["platform"]], R.version[["arch"]], R.version[["os"]])))',
    sprintf("options(repos = %s)", ktv_deparse(repos)),
    ktv_net_setup_line(),
    sprintf(".libPaths(c(%s, .libPaths()))", ktv_deparse(lib)),
    ktv_unlock_line(ktv_deparse(lib)),
    sprintf("install.packages(%s, lib = %s, quiet = %s)",
            ktv_deparse(pkgs), ktv_deparse(lib), if (quiet) "TRUE" else "FALSE")
  ), script)
  status <- system2(ktv_rscript(), shQuote(script))
  if (!identical(status, 0L)) ktv_say("(the installer reported an error; checking again below)")
  invisible(status)
}

#' A value as R code (for the script the other R runs)
#' @noRd
ktv_deparse <- function(x) paste(deparse(x, width.cutoff = 500L), collapse = " ")

#' CRAN's current and previous R release, e.g. c(release = "4.6.2", oldrel = "4.5.3")
#'
#' r-universe and CRAN build Windows and macOS packages for these two (and R-devel); an older R gets
#' no new pre-built packages, so updating it would need Rtools to compile. NULL when CRAN cannot
#' be reached.
#' @noRd
ktv_r_releases <- function(url = "https://cloud.r-project.org/src/base/VERSION-INFO.dcf") {
  old <- options(timeout = 15)
  on.exit(options(old), add = TRUE)
  d <- tryCatch({
    con <- url(url)
    on.exit(close(con), add = TRUE)
    read.dcf(con, fields = c("Release", "Old-release"))
  }, error = function(e) NULL, warning = function(w) NULL)
  if (is.null(d) || anyNA(d[1, ])) return(NULL)
  c(release = unname(d[1, "Release"]), oldrel = unname(d[1, "Old-release"]))
}

#' Whether an R version still gets pre-built packages: its x.y is at least the old release's x.y
#' @noRd
ktv_r_supported <- function(rv, oldrel) {
  xy <- function(v) package_version(sub("^([0-9]+\\.[0-9]+).*$", "\\1", as.character(v)))
  xy(rv) >= xy(oldrel)
}

#' This R's Rscript
#' @noRd
ktv_rscript <- function() {
  exe <- if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript"
  ktv_stable_rscript(file.path(R.home("bin"), exe))
}

#' A path to this R's Rscript that survives an R upgrade
#'
#' Homebrew's R lives in .../Cellar/r/<version>/; a shortcut there breaks at the next
#' `brew upgrade`. /opt/homebrew/bin/Rscript (and CRAN's R.framework/Resources) follow upgrades.
#' Used only when it is this same R.
#' @noRd
ktv_stable_rscript <- function(rscript) {
  if (.Platform$OS.type == "windows") return(rscript)
  home <- normalizePath(R.home(), mustWork = FALSE)
  for (cand in c("/Library/Frameworks/R.framework/Resources/bin/Rscript",
                 "/opt/homebrew/bin/Rscript", "/usr/local/bin/Rscript")) {
    if (!file.exists(cand)) next
    real <- normalizePath(cand, mustWork = FALSE)
    if (startsWith(real, paste0(home, "/"))) return(cand)
    if (grepl("/Cellar/r/", real) && startsWith(home, sub("/bin/Rscript$", "", real))) return(cand)
  }
  rscript
}

#' Whether the repositories have a newer version of a package than the one installed (or it is
#' not installed and they have it)
#' @noRd
ktv_repo_is_newer <- function(pkg, repos, lib.loc = NULL) {
  repo <- ktv_repo_version(pkg, repos)
  have <- ktv_installed_version(pkg, lib.loc)
  !is.na(repo) && (is.na(have) || utils::compareVersion(repo, have) > 0)
}

#' Print one line (message(), so suppressMessages() can hide it)
#' @noRd
ktv_say <- function(...) message(paste0(...))

#' KIT packages installed in a version older than the KIT release (or not installed)
#' @noRd
ktv_behind_release <- function(release, lib.loc = NULL) {
  if (is.null(release)) return(character(0))
  behind <- vapply(seq_len(nrow(release)), function(i) {
    have <- ktv_installed_version(release$pkg[i], lib.loc)
    is.na(have) || utils::compareVersion(have, release$version[i]) < 0
  }, logical(1))
  release$pkg[behind]
}

#' Whether this R installs every package from source (no pre-built packages)
#'
#' CRAN's R for macOS and Windows installs pre-built packages; Homebrew's R on a Mac (and an R
#' built from source) has `.Platform$pkgType == "source"`, so RTMB, stringi and the rest are
#' compiled, which takes minutes each. On Linux, Posit Package Manager serves pre-built packages
#' as "source", so this is FALSE there.
#' @noRd
ktv_source_only_r <- function(sysname = Sys.info()[["sysname"]], pkg_type = .Platform$pkgType) {
  sysname %in% c("Darwin", "Windows") && identical(pkg_type, "source")
}

#' Installed packages built by another R on this Mac (another platform string, for example
#' Homebrew's "aarch64-apple-darwin24.4.0" against CRAN's "aarch64-apple-darwin20")
#'
#' Only on a Mac R with pre-built packages: Homebrew's R would otherwise rebuild what CRAN's R
#' installed, and the other way round.
#' @noRd
ktv_foreign_built <- function(pkgs, lib.loc = NULL, platform = R.version$platform,
                              sysname = Sys.info()[["sysname"]], source_only = ktv_source_only_r()) {
  if (!identical(sysname, "Darwin") || source_only) return(character(0))
  built <- vapply(pkgs, function(p) {
    path <- system.file("DESCRIPTION", package = p, lib.loc = lib.loc)
    if (!nzchar(path)) return(NA_character_)
    b <- read.dcf(path, fields = "Built")[1, 1]
    if (is.na(b)) NA_character_ else trimws(strsplit(b, ";", fixed = TRUE)[[1]][2])
  }, character(1))
  # A package without compiled code has no platform and works in any R
  pkgs[!is.na(built) & nzchar(built) & built != platform]
}

#' Packages with a newer version in the repositories, counting only the copy R loads
#'
#' utils::old.packages() looks at every library. An older copy in a library R does not load from
#' (often R's own library, under a newer copy in the user library) would be listed again on every
#' update, and installed again each time.
#' @noRd
ktv_old_packages <- function(repos, lib = .libPaths()) {
  op <- tryCatch(utils::old.packages(lib.loc = lib, repos = repos, type = ktv_old_type()),
                 error = function(e) NULL)
  ktv_old_loaded(ktv_old_kit_newer(op), lib)
}

#' Drop the KIT packages whose version in the repositories is not higher than the installed one
#'
#' Since R 4.6.0, old.packages() also lists a package whose version is the same when the
#' repository's binary was built later than the installed copy. r-universe builds the KIT packages
#' again after every commit, without a new version, and the update installs them again from the KIT
#' release: the same version, minutes per package on a lab computer, after every such commit. The
#' other packages keep R's rule (their repository's newer build is what gets installed).
#' @noRd
ktv_old_kit_newer <- function(op, kit = KTV_KIT_PKGS) {
  if (is.null(op) || nrow(op) == 0) return(op)
  newer <- mapply(function(have, repo) {
    is.na(have) || is.na(repo) || utils::compareVersion(repo, have) > 0
  }, op[, "Installed"], op[, "ReposVer"], USE.NAMES = FALSE)
  op[!(op[, "Package"] %in% kit) | newer, , drop = FALSE]
}

#' Which versions old.packages() compares with: the pre-built ones where R installs those (CRAN's R
#' on a Mac or Windows), else the sources
#'
#' With the default type ("both" on a Mac), a package whose source is newer than its pre-built
#' version (CRAN builds the binaries a day or two later) counts as old, but the update installs the
#' same pre-built version again: every update until the binary catches up.
#' @noRd
ktv_old_type <- function(pkg_type = .Platform$pkgType) {
  if (identical(pkg_type, "source")) "source" else "binary"
}

#' The rows of an old.packages() matrix whose library is the first one that has the package
#' @noRd
ktv_old_loaded <- function(op, lib) {
  if (is.null(op) || nrow(op) == 0) return(character())
  norm <- function(p) normalizePath(p, winslash = "/", mustWork = FALSE)
  first <- vapply(op[, "Package"], function(p) {
    has <- lib[file.exists(file.path(lib, p, "DESCRIPTION"))]
    if (length(has) == 0) NA_character_ else norm(has[1])
  }, character(1))
  unique(unname(op[!is.na(first) & norm(op[, "LibPath"]) == first, "Package"]))
}

#' Network settings for the child R that downloads packages
#'
#' R's default 60-second download timeout drops packages when a whole class downloads at once on
#' one connection; and on Windows some campus networks block the certificate revocation check.
#' @noRd
ktv_net_setup_line <- function() {
  paste0(
    "options(timeout = max(900, getOption('timeout'))); ",
    "if (.Platform$OS.type == 'windows' && !nzchar(Sys.getenv('R_LIBCURL_SSL_REVOKE_BEST_EFFORT'))) ",
    "Sys.setenv(R_LIBCURL_SSL_REVOKE_BEST_EFFORT = 'TRUE')"
  )
}
