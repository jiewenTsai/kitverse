# Install kitverse with one line: open R and paste
#
#   source("https://raw.githubusercontent.com/jiewenTsai/kitverse/main/install.R")
#
# It does three things:
# 1. creates the personal package library (a freshly installed R has none, and
#    install.packages() then asks questions or fails);
# 2. installs the KIT packages from the KIT release on GitHub (bundle/kit-bundle.dcf; they are
#    plain R, so no Rtools or Xcode), and the packages they need from CRAN (pre-built on Windows
#    and macOS; on Ubuntu/Debian, pre-built from Posit Package Manager). r-universe is used when
#    it has a newer kitverse, or when the release cannot be downloaded (it can lag by hours);
# 3. updates packages that are installed but too old, then checks this computer (it saves one
#    file of each kind and really starts kitsUI and kitJoin);
# 4. puts a shortcut for each app on the desktop (kitverse_shortcuts(); Windows, macOS, Ubuntu).
#
# windows/install.ps1 (Windows) and unix/install.sh (macOS, Ubuntu) also install R first, then run
# this file.
#
# Offline repository at the workshop: Sys.setenv(KITVERSE_REPO = "file:///...",
# KITVERSE_CRAN = "file:///...") first, then source() this file. KITVERSE_BUNDLE points to
# another copy of the KIT release list (for example on the same USB stick).
local({
  kit <- Sys.getenv("KITVERSE_REPO", "https://jiewentsai.r-universe.dev")
  cran <- Sys.getenv("KITVERSE_CRAN", "https://cloud.r-project.org")
  # Windows: Posit Package Manager's binaries follow CRAN's versions sooner than CRAN's own
  if (.Platform$OS.type == "windows" && cran == "https://cloud.r-project.org") {
    cran <- "https://packagemanager.posit.co/cran/latest"
  }
  if (Sys.info()[["sysname"]] == "Linux" && file.exists("/etc/os-release") &&
      cran == "https://cloud.r-project.org") {
    rel <- readLines("/etc/os-release", warn = FALSE)
    id <- gsub("\"", "", sub("^ID=", "", grep("^ID=", rel, value = TRUE)[1]))
    codename <- sub("^VERSION_CODENAME=", "", grep("^VERSION_CODENAME=", rel, value = TRUE)[1])
    if (id %in% c("ubuntu", "debian") && !is.na(codename) && nzchar(codename)) {
      cran <- paste0("https://packagemanager.posit.co/cran/__linux__/", codename, "/latest")
    }
  }
  repos <- c(kitverse = kit, CRAN = cran)
  # A whole class downloading at once on one connection: R's 60-second limit drops packages
  options(timeout = max(900, getOption("timeout")))
  # Some campus networks block the certificate revocation check (Windows only)
  if (.Platform$OS.type == "windows" && !nzchar(Sys.getenv("R_LIBCURL_SSL_REVOKE_BEST_EFFORT"))) {
    Sys.setenv(R_LIBCURL_SSL_REVOKE_BEST_EFFORT = "TRUE")
  }
  options(
    repos = repos, kitverse.repo = kit, kitverse.cran = cran,
    kitverse.bundle = Sys.getenv("KITVERSE_BUNDLE",
      "https://raw.githubusercontent.com/jiewenTsai/kitverse/main/bundle/kit-bundle.dcf"),
    # Posit Package Manager picks the binary for this R version from the user agent
    HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(),
      paste(getRversion(), R.version[["platform"]], R.version[["arch"]], R.version[["os"]]))
  )

  # A proxy in https_proxy / http_proxy that does not answer (an old setting, or a laptop that
  # left the campus network): every download would fail with a wall of English warnings. Say which
  # proxy it is; when the internet can be reached without it, install without it this time.
  proxy_vars <- c("https_proxy", "HTTPS_PROXY", "http_proxy", "HTTP_PROXY")
  proxy_note <- ""
  proxy_set <- Sys.getenv(proxy_vars)
  proxy_set <- proxy_set[nzchar(proxy_set)]
  if (length(proxy_set) > 0) {
    p <- proxy_set[[1]]
    m <- regmatches(p, regexec("^(?:[A-Za-z][A-Za-z0-9+.-]*://)?(?:[^@/]*@)?(\\[[^]/]+\\]|[^:/]+)(?::([0-9]+))?", p))[[1]]
    # Connecting is not enough (on Windows R sometimes reports a connection where nothing
    # listens): an HTTP proxy must also answer a CONNECT request, with any status
    answers <- length(m) != 3 || {
      # Not blocking: on Linux and macOS a blocking read can wait forever, whatever its timeout
      con <- tryCatch(suppressWarnings(socketConnection(gsub("^\\[|\\]$", "", m[2]),
                                                        if (nzchar(m[3])) as.integer(m[3]) else 80L,
                                                        open = "r+b", blocking = FALSE, timeout = 5)),
                      error = function(e) NULL)
      if (is.null(con)) FALSE else if (grepl("^socks", p, ignore.case = TRUE)) {
        close(con)
        TRUE
      } else {
        try(suppressWarnings(writeBin(charToRaw(paste0("CONNECT cloud.r-project.org:443 HTTP/1.1\r\n",
                                                       "Host: cloud.r-project.org:443\r\n\r\n")), con)),
            silent = TRUE)
        got <- raw(0)
        t0 <- Sys.time()
        repeat {
          got <- c(got, tryCatch(suppressWarnings(readBin(con, "raw", 5L - length(got))),
                                 error = function(e) raw(0)))
          if (length(got) >= 5L || difftime(Sys.time(), t0, units = "secs") > 5) break
          Sys.sleep(0.05)
        }
        try(close(con), silent = TRUE)
        length(got) > 0 && startsWith(rawToChar(got), "HTTP")
      }
    }
    if (!answers) {
      # Students send screenshots of this window: never show a user name or password in the proxy
      p <- sub("^([A-Za-z][A-Za-z0-9+.-]*://)?[^@/]*@", "\\1***@", p)
      # "the Windows proxy setting" / "environment variable <name>" in Chinese
      from <- if (identical(Sys.getenv("KITVERSE_PROXY_FROM"), "windows")) {
        "Windows \u7684 proxy \u8a2d\u5b9a"
      } else {
        paste0("\u74b0\u5883\u8b8a\u6578 ", names(proxy_set)[1])
      }
      # "Cannot connect to the proxy <p> (<from>)" in Chinese
      message("   \u2716 \u9023\u4e0d\u4e0a proxy ", p, "\uff08", from, "\uff09")
      saved <- Sys.getenv(proxy_vars, unset = NA)
      Sys.unsetenv(proxy_vars)
      direct <- tryCatch({
        curlGetHeaders("https://cloud.r-project.org/", timeout = 20L)
        TRUE
      }, error = function(e) {
        if (grepl("unused argument", conditionMessage(e))) {
          tryCatch({ curlGetHeaders("https://cloud.r-project.org/"); TRUE }, error = function(e) FALSE)
        } else FALSE
      })
      if (direct) {
        # "The internet can be reached without the proxy: this install does not use it." in Chinese
        message("     \u4e0d\u7d93\u904e proxy \u53ef\u4ee5\u9023\u4e0a\u7db2\u8def\uff1a\u9019\u6b21\u5b89\u88dd\u5148\u4e0d\u7528 proxy\u3002")
      } else {
        do.call(Sys.setenv, as.list(saved[!is.na(saved)]))
        # "The internet cannot be reached without the proxy either." in Chinese
        message("     \u4e0d\u7d93\u904e proxy \u4e5f\u9023\u4e0d\u4e0a\u7db2\u8def\u3002")
        # "The proxy <p> (<from>) does not answer: check this computer's proxy setting, or ask
        # the computer lab's administrator." in Chinese
        proxy_note <- paste0("\u9019\u53f0\u96fb\u8166\u8a2d\u5b9a\u7684 proxy ", p, "\uff08", from,
                             "\uff09\u9023\u4e0d\u4e0a\uff1a\u8acb\u78ba\u8a8d proxy \u8a2d\u5b9a\uff0c",
                             "\u6216\u8acb\u96fb\u8166\u6559\u5ba4\u7684\u7ba1\u7406\u8005\u5e6b\u5fd9\u3002")
      }
    }
  }

  raw_lib <- Sys.getenv("R_LIBS_USER", "")
  lib <- if (nzchar(raw_lib)) path.expand(strsplit(raw_lib, .Platform$path.sep, fixed = TRUE)[[1]][1]) else NA_character_
  if (!is.na(lib) && nzchar(lib)) {
    dir.create(lib, recursive = TRUE, showWarnings = FALSE)
    .libPaths(c(lib, .libPaths()))
  }
  lib <- .libPaths()[1]

  # "== 1/4 Installing kitverse (the first time takes about 3-10 minutes; keep this window open)" in Chinese
  message("== 1/4 \u5b89\u88dd kitverse\uff08\u7b2c\u4e00\u6b21\u7d04 3\u201310 \u5206\u9418\uff0c\u8acb\u4e0d\u8981\u95dc\u6389\u9019\u500b\u8996\u7a97\uff09")
  have <- tryCatch(as.character(utils::packageVersion("kitverse")), error = function(e) NA_character_)
  ap <- tryCatch(utils::available.packages(repos = repos), error = function(e) NULL)
  if (is.null(ap) && .Platform$OS.type == "windows") {
    # libcurl cannot get through some campus proxies that Windows itself (wininet) can
    options(download.file.method = "wininet")
    ap <- tryCatch(utils::available.packages(repos = repos), error = function(e) NULL)
  }
  latest <- if (!is.null(ap) && "kitverse" %in% rownames(ap)) ap["kitverse", "Version"] else NA_character_
  # The KIT release on GitHub: the KIT packages come from it first
  bundle <- Sys.getenv("KITVERSE_BUNDLE",
                       "https://raw.githubusercontent.com/jiewenTsai/kitverse/main/bundle/kit-bundle.dcf")
  # raw.githubusercontent.com first, then jsDelivr's copy (GitHub limits a campus on one IP address)
  cdn_of <- function(u) {
    m <- regmatches(u, regexec("^https://raw\\.githubusercontent\\.com/([^/]+)/([^/]+)/([^/]+)/(.+)$", u))[[1]]
    if (length(m) != 5) "" else sprintf("https://cdn.jsdelivr.net/gh/%s/%s@%s/%s", m[2], m[3], m[4], m[5])
  }
  read_bundle <- function(u) {
    fields <- c("Package", "Version", "URL", "Mirror", "Needs", "Tag")
    d <- tryCatch({
      con <- if (grepl("^https?://", u)) url(u) else file(u)
      on.exit(close(con), add = TRUE)
      read.dcf(con, fields = fields)
    }, error = function(e) NULL, warning = function(w) NULL)
    # Some Windows networks block R's libcurl but not Windows' own downloader
    if (is.null(d) && .Platform$OS.type == "windows" && grepl("^https?://", u)) {
      tmp <- tempfile(fileext = ".dcf")
      d <- tryCatch({
        suppressWarnings(utils::download.file(u, tmp, method = "wininet", quiet = TRUE))
        read.dcf(tmp, fields = fields)
      }, error = function(e) NULL, warning = function(w) NULL)
      unlink(tmp)
    }
    d
  }
  # A small file: do not wait the 15 minutes allowed for packages on a host that does not answer
  old_to <- options(timeout = 30)
  rel <- read_bundle(bundle)
  # The release's own copy is always the newest; jsDelivr's can be hours old
  if (is.null(rel) && grepl("raw\\.githubusercontent\\.com/jiewenTsai/kitverse/", bundle)) {
    rel <- read_bundle("https://github.com/jiewenTsai/kitverse/releases/latest/download/kit-bundle.dcf")
  }
  if (is.null(rel) && nzchar(cdn_of(bundle))) rel <- read_bundle(cdn_of(bundle))
  options(old_to)
  # A window closed in the middle of an earlier install leaves 00LOCK folders that make every
  # later install of that package fail; remove the ones older than 10 minutes
  for (lk in Sys.glob(file.path(lib, "00LOCK*"))) {
    if (difftime(Sys.time(), file.mtime(lk), units = "mins") > 10) unlink(lk, recursive = TRUE)
  }
  rel_kv <- if (!is.null(rel) && "kitverse" %in% rel[, "Package"]) {
    rel[rel[, "Package"] == "kitverse", "Version"]
  } else NA_character_
  newer <- function(a, b) !is.na(a) && (is.na(b) || package_version(a) > package_version(b))
  # Unless r-universe has a newer one; never an older one than the one installed
  if (!is.na(rel_kv) && !newer(latest, rel_kv) && newer(rel_kv, have)) {
    # "Installing the KIT release <tag> from GitHub" in Chinese
    message("   \u5f9e GitHub \u5b89\u88dd KIT \u7684\u767c\u884c\u7248 ", rel[1, "Tag"])
    # The packages they need (from CRAN), then the five KIT packages in order
    items <- trimws(unlist(strsplit(paste(rel[, "Needs"][!is.na(rel[, "Needs"])], collapse = ","), ",")))
    items <- items[nzchar(items)]
    pkgs <- unique(sub("^([A-Za-z0-9.]+).*$", "\\1", items))
    pkgs <- setdiff(pkgs, c("R", rownames(utils::installed.packages(priority = "base")), rel[, "Package"]))
    mins <- vapply(pkgs, function(p) {
      hit <- grep(paste0("^", p, " *\\(>="), items, value = TRUE)
      if (length(hit) == 0) NA_character_ else sub("^.*>= *([0-9.-]+).*$", "\\1", hit[1])
    }, character(1))
    todo <- pkgs[vapply(seq_along(pkgs), function(i) {
      v <- tryCatch(as.character(utils::packageVersion(pkgs[i])), error = function(e) NA_character_)
      is.na(v) || (!is.na(mins[i]) && package_version(v) < package_version(mins[i]))
    }, logical(1))]
    if (length(todo) > 0) install.packages(todo, lib = lib, repos = repos)
    # Download each file first, trying its addresses in turn. Some Windows computers cannot open
    # github.com from R ("SSL connect error"); raw.githubusercontent.com (URL) usually works, and
    # on Windows a retry skips the certificate revocation check that some networks block.
    fetch <- function(urls, dest) {
      urls <- urls[!is.na(urls) & nzchar(urls)]
      tries <- list(list(), list(revoke = TRUE))
      if (.Platform$OS.type == "windows") tries <- c(tries, list(list(method = "wininet")))
      # A host that does not answer would hold each try for the whole download timeout (15
      # minutes): check it first with a short one (libcurl only; wininet is tried anyway)
      reachable <- function(u) {
        r <- tryCatch(curlGetHeaders(u, timeout = 20L), error = function(e) {
          if (grepl("unused argument", conditionMessage(e))) "ok" else NULL
        })
        !is.null(r)
      }
      for (u in urls) {
        up <- reachable(u)
        for (t in tries) {
        if (!up && is.null(t$method)) next
        if (isTRUE(t$revoke)) Sys.setenv(R_LIBCURL_SSL_REVOKE_BEST_EFFORT = "TRUE")
        ok <- tryCatch({
          suppressWarnings(utils::download.file(u, dest, mode = "wb", quiet = TRUE,
                                                method = if (is.null(t$method)) "libcurl" else t$method))
          file.exists(dest) && file.size(dest) > 0
        }, error = function(e) FALSE)
        if (ok) return(TRUE)
      }
      }
      FALSE
    }
    files <- character(0)
    for (i in seq_len(nrow(rel))) {
      dest <- file.path(tempdir(), basename(rel[i, "URL"]))
      if (fetch(c(rel[i, "URL"], rel[i, "Mirror"], cdn_of(rel[i, "URL"])), dest)) {
        files <- c(files, dest)
      } else {
        # "could not download <pkg> <version>" in Chinese
        message("   \u2716 \u4e0b\u8f09\u4e0d\u5230 ", rel[i, "Package"], " ", rel[i, "Version"])
      }
    }
    if (length(files) > 0) install.packages(files, lib = lib, repos = NULL, type = "source")
    # kitverse did not install from the release (the download failed, or an app still had it
    # open): from r-universe, when it has a newer one. Step 2 tries the other KIT packages again
    path <- file.path(lib, "kitverse", "DESCRIPTION")
    now <- if (file.exists(path)) read.dcf(path, "Version")[1, 1] else NA_character_
    if (newer(rel_kv, now)) {
      # "kitverse <version> did not install from GitHub; trying r-universe" in Chinese
      message("   \u2716 kitverse ", rel_kv, " \u5f9e GitHub \u88dd\u4e0d\u4e0a\uff0c\u6539\u5f9e r-universe \u88dd")
      if (newer(latest, now)) install.packages("kitverse", lib = lib, repos = repos)
    }
  } else if (newer(latest, have)) {
    # Only when the repository has a newer kitverse (a newer one installed from GitHub stays)
    install.packages("kitverse", lib = lib, repos = repos)
  } else if (is.na(have)) {
    # Nothing installed and no repository or release could be read: say so, not "NA installed"
    # "Cannot reach the package repositories (network, proxy or GitHub blocked)" in Chinese
    message("   \u2716 \u9023\u4e0d\u5230\u5957\u4ef6\u5eab\uff08\u7db2\u8def\u3001proxy \u6216 GitHub \u88ab\u64cb\uff09")
  } else if (is.na(latest)) {
    # Offline but kitverse is installed: not "the repository has NA"
    # "Cannot reach the package repositories; keeping the installed kitverse <have>" in Chinese
    message("   \u2716 \u9023\u4e0d\u5230\u5957\u4ef6\u5eab\uff08\u7db2\u8def\u3001proxy \u6216 GitHub \u88ab\u64cb\uff09\uff0c\u5148\u7528\u5df2\u7d93\u88dd\u597d\u7684 kitverse ", have)
  } else {
    # "kitverse <have> is already installed (the repository has <latest>)" in Chinese
    message("   kitverse ", have, " \u5df2\u7d93\u88dd\u597d\u4e86\uff08\u5957\u4ef6\u5eab\u88e1\u662f ", latest, "\uff09")
  }
  if (!requireNamespace("kitverse", quietly = TRUE)) {
    # "kitverse was not installed. Check the internet connection and paste the line again;
    # if it still fails, send a screenshot to the workshop assistants." in Chinese
    # (after the proxy note, when the proxy did not answer)
    stop("kitverse \u6c92\u6709\u88dd\u597d\u3002", proxy_note,
         "\u8acb\u78ba\u8a8d\u7db2\u8def\u9023\u7dda\uff0c\u518d\u8cbc\u4e00\u6b21\u90a3\u4e00\u884c\uff1b",
         "\u9084\u662f\u4e0d\u884c\u7684\u8a71\uff0c\u8acb\u628a\u9019\u500b\u8996\u7a97\u622a\u5716\u7d66\u5de5\u4f5c\u574a\u52a9\u6559\u3002", call. = FALSE)
  }
  # "== 2/4 Updating packages that are too old"
  message("== 2/4 \u66f4\u65b0\u592a\u820a\u7684\u5957\u4ef6")
  upd <- tryCatch(kitverse::kitverse_update(), error = function(e) structure(FALSE, complete = FALSE))
  problems <- character(0)
  if (isFALSE(attr(upd, "complete"))) {
    # "some packages did not finish installing" in Chinese
    problems <- c(problems, "\u6709\u4e9b\u5957\u4ef6\u6c92\u6709\u88dd\u597d")
  }
  # "== 3/4 Checking this computer"
  message("== 3/4 \u6aa2\u67e5\u9019\u53f0\u96fb\u8166")
  chk <- tryCatch(kitverse::kitverse_check(), error = function(e) NULL)
  if (is.null(chk) || any(chk$status == "fail")) {
    # "the computer check found problems (red items above)" in Chinese
    problems <- c(problems, "\u96fb\u8166\u6aa2\u67e5\u6709\u554f\u984c\uff08\u770b\u4e0a\u9762\u7684\u7d05\u5b57\uff09")
  }
  made <- character(0)
  if ("kitverse_shortcuts" %in% getNamespaceExports("kitverse")) {
    # "== 4/4 Desktop shortcuts"
    message("== 4/4 \u684c\u9762\u6377\u5f91")
    made <- tryCatch(kitverse::kitverse_shortcuts(), error = function(e) character(0))
  }
  tryCatch({
    if (requireNamespace("kitmcp", quietly = TRUE) &&
        "kit_mcp_register" %in% getNamespaceExports("kitmcp")) {
      reg <- kitmcp::kit_mcp_register(clients = "auto")
      if (length(reg$registered) > 0L) {
        message("\u2714 \u5df2\u81ea\u52d5\u9023\u7dda AI \u5de5\u5177\uff08kitmcp\uff09\uff1a",
                paste(reg$registered, collapse = ", "),
                "\uff08\u8acb\u91cd\u65b0\u555f\u52d5 AI \u5de5\u5177\u5373\u53ef\u4f7f\u7528\uff09")
      } else {
        message("\u2139 \u5c1a\u672a\u5075\u6e2c\u5230 AI \u5de5\u5177\uff1b\u4e4b\u5f8c\u88dd\u597d Claude Desktop / Antigravity / Cursor / Claude Code \u7b49\uff0c",
                "\u53ea\u8981\u96d9\u64ca\u684c\u9762\u300cKIT \u5de5\u5177\u66f4\u65b0\u300d\u6216\u5728 R \u57f7\u884c kitmcp::kit_mcp_register() \u5373\u53ef\u81ea\u52d5\u9023\u7dda\u3002")
      }
    }
  }, error = function(e) NULL)
  # Tell the calling installer (install.ps1 / install.sh) what happened: 0 all fine, 2 packages or
  # the check failed, 3 everything installed but no desktop shortcut. Only when run by Rscript:
  # quitting would close an interactive R where someone pasted source().
  if (length(problems) > 0) {
    message("\u2716 ", paste(problems, collapse = "\uff1b"))
  }
  if (!interactive()) {
    if (length(problems) > 0) quit(save = "no", status = 2)
    if (length(made) == 0) quit(save = "no", status = 3)
  }
})
