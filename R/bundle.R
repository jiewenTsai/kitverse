# The KIT release on GitHub: where the KIT packages come from first
#
# r-universe rebuilds the KIT packages after each push, but it can lag by hours, and once (2026-11-04)
# its own deploy step failed and it stopped updating for two days. So the KIT packages come from the
# KIT release, and from r-universe only when it has a newer version or the release cannot be
# downloaded. A KIT release is one GitHub release
# of the kitverse repository with the five KIT packages as source tarballs, listed in
# bundle/kit-bundle.dcf (package, version, download address, and the other packages it needs). All
# five are plain R (no compiled code), so a source tarball installs on Windows and macOS without
# Rtools or Xcode; the packages they need still come as pre-built packages from CRAN.
#
# Release downloads come from github.com, not the GitHub API, so 80 people in one room do not hit
# GitHub's limit of 60 API requests per hour.

# The KIT packages, in the order they are installed (each needs only the ones before it)
KTV_KIT_PKGS <- c("kitDesign", "kits", "kitJoin", "kitsUI", "kitmcp", "kitverse")

#' Where the list of the current KIT release is
#' @noRd
ktv_bundle_url <- function() {
  getOption("kitverse.bundle",
            "https://raw.githubusercontent.com/jiewenTsai/kitverse/main/bundle/kit-bundle.dcf")
}

#' The current KIT release on GitHub
#'
#' Reads `bundle/kit-bundle.dcf` of the kitverse repository: one entry per KIT package with its
#' version and the address of its source tarball in the GitHub release. `options(kitverse.bundle = )`
#' points somewhere else (for example a copy on a USB stick at the workshop).
#'
#' @param url Address (or file path) of the list.
#' @return A data frame: `pkg`, `version`, `url`, `mirror` (a second address), `needs` (the other packages it needs, as in
#'   DESCRIPTION), `tag`. `NULL` when the list cannot be read.
#' @examples
#' \donttest{kitverse_release()}
#' @export
kitverse_release <- function(url = ktv_bundle_url()) {
  # A small file: 30 seconds, not the 15 minutes the installer allows for packages
  old <- options(timeout = 30)
  on.exit(options(old), add = TRUE)
  read_one <- function(u) {
    fields <- c("Package", "Version", "URL", "Mirror", "Needs", "Tag")
    d <- tryCatch({
      con <- if (grepl("^https?://", u)) url(u) else file(u)
      on.exit(close(con), add = TRUE)
      read.dcf(con, fields = fields)
    }, error = function(e) NULL, warning = function(w) NULL)
    # Some Windows networks block R's libcurl but not Windows' own downloader
    if (is.null(d) && .Platform$OS.type == "windows" && grepl("^https?://", u)) {
      tmp <- tempfile(fileext = ".dcf")
      on.exit(unlink(tmp), add = TRUE)
      d <- tryCatch({
        suppressWarnings(utils::download.file(u, tmp, method = "wininet", quiet = TRUE))
        read.dcf(tmp, fields = fields)
      }, error = function(e) NULL, warning = function(w) NULL)
    }
    d
  }
  d <- read_one(url)
  # raw.githubusercontent.com limited or blocked (a whole class on one campus IP): the release's
  # own copy (always the newest), then jsDelivr's (can be hours old)
  if (is.null(d) && identical(url, "https://raw.githubusercontent.com/jiewenTsai/kitverse/main/bundle/kit-bundle.dcf")) {
    d <- read_one("https://github.com/jiewenTsai/kitverse/releases/latest/download/kit-bundle.dcf")
  }
  cdn <- ktv_jsdelivr(url)
  if (is.null(d) && nzchar(cdn)) d <- read_one(cdn)
  if (is.null(d) || nrow(d) == 0 || anyNA(d[, c("Package", "Version", "URL")])) return(NULL)
  data.frame(pkg = d[, "Package"], version = d[, "Version"], url = d[, "URL"],
             mirror = ifelse(is.na(d[, "Mirror"]), "", d[, "Mirror"]),
             needs = ifelse(is.na(d[, "Needs"]), "", d[, "Needs"]),
             tag = ifelse(is.na(d[, "Tag"]), "", d[, "Tag"]), stringsAsFactors = FALSE)
}

#' The KIT packages to install from the release: those the release has in the same or a newer
#' version than the repositories (or the repositories do not have)
#'
#' @param release kitverse_release(); repos the repositories (r-universe first)
#' @return The package names, in install order
#' @noRd
ktv_from_release <- function(release, repos, pkgs = release$pkg) {
  if (is.null(release)) return(character(0))
  ap <- tryCatch(suppressWarnings(utils::available.packages(repos = repos)), error = function(e) NULL)
  lag <- vapply(pkgs, function(p) {
    rel <- release$version[release$pkg == p]
    if (length(rel) == 0) return(FALSE)
    have <- if (!is.null(ap) && p %in% rownames(ap)) ap[p, "Version"] else NA_character_
    is.na(have) || utils::compareVersion(have, rel) <= 0
  }, logical(1))
  intersect(release$pkg, pkgs[lag])
}

#' Install KIT packages from the GitHub release (in a separate R)
#'
#' First the packages they need from CRAN (missing or older than required), then the tarballs in
#' order. All of `pkgs` are reinstalled; the packages they need only when missing or too old.
#' @noRd
ktv_bundle_install <- function(pkgs, release, lib, cran, quiet = FALSE) {
  rel <- release[match(intersect(release$pkg, pkgs), release$pkg), , drop = FALSE]
  if (nrow(rel) == 0) return(invisible(0L))
  needs <- ktv_parse_deps(rel$needs)
  needs <- needs[!needs$pkg %in% c(ktv_base_pkgs(), KTV_KIT_PKGS), , drop = FALSE]
  script <- tempfile("kitverse-release-", fileext = ".R")
  on.exit(unlink(script), add = TRUE)
  writeLines(c(
    'options(HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(), paste(getRversion(), R.version[["platform"]], R.version[["arch"]], R.version[["os"]])))',
    sprintf("options(repos = %s)", ktv_deparse(c(CRAN = unname(cran)))),
    ktv_net_setup_line(),
    sprintf("lib <- %s", ktv_deparse(lib)),
    ".libPaths(c(lib, .libPaths()))",
    sprintf("needs <- %s", ktv_deparse(needs)),
    "too_old <- function(p, min) {",
    "  path <- system.file('DESCRIPTION', package = p)",
    "  if (!nzchar(path)) return(TRUE)",
    "  !is.na(min) && utils::compareVersion(read.dcf(path, 'Version')[1, 1], min) < 0",
    "}",
    "todo <- unique(needs$pkg[mapply(too_old, needs$pkg, needs$min)])",
    ktv_unlock_line(),
    sprintf("if (length(todo) > 0) install.packages(todo, lib = lib, quiet = %s)", quiet),
    # Each file from its first address that works (see install.R: some Windows computers cannot
    # open github.com from R, and some networks block the certificate revocation check)
    "fetch <- function(urls, dest) {",
    "  urls <- urls[!is.na(urls) & nzchar(urls)]",
    "  tries <- list(list(), list(revoke = TRUE))",
    "  if (.Platform$OS.type == 'windows') tries <- c(tries, list(list(method = 'wininet')))",
    "  for (u in urls) {",
    "  up <- !is.null(tryCatch(curlGetHeaders(u, timeout = 20L), error = function(e) if (grepl('unused argument', conditionMessage(e))) 'ok' else NULL))",
    "  for (t in tries) {",
    "    if (!up && is.null(t$method)) next",
    "    if (isTRUE(t$revoke)) Sys.setenv(R_LIBCURL_SSL_REVOKE_BEST_EFFORT = 'TRUE')",
    "    ok <- tryCatch({",
    "      suppressWarnings(utils::download.file(u, dest, mode = 'wb', quiet = TRUE,",
    "        method = if (is.null(t$method)) 'libcurl' else t$method))",
    "      file.exists(dest) && file.size(dest) > 0",
    "    }, error = function(e) FALSE)",
    "    if (ok) return(TRUE)",
    "  }",
    "  }",
    "  FALSE",
    "}",
    sprintf("urls <- %s", ktv_deparse(rel$url)),
    sprintf("mirrors <- %s", ktv_deparse(rel$mirror)),
    sprintf("cdn <- %s", ktv_deparse(vapply(rel$url, ktv_jsdelivr, character(1), USE.NAMES = FALSE))),
    "files <- character(0)",
    "for (i in seq_along(urls)) {",
    "  dest <- file.path(tempdir(), basename(urls[i]))",
    "  if (fetch(c(urls[i], mirrors[i], cdn[i]), dest)) files <- c(files, dest)",
    "  else message('could not download ', basename(urls[i]))",
    "}",
    sprintf("if (length(files) > 0) install.packages(files, lib = lib, repos = NULL, type = 'source', quiet = %s)",
            quiet)
  ), script)
  status <- system2(ktv_rscript(), shQuote(script))
  if (!identical(status, 0L)) ktv_say("(the installer reported an error; checking again below)")
  invisible(status)
}

#' The jsDelivr address of a raw.githubusercontent.com file ("" for other addresses)
#'
#' A third place to download from when GitHub limits a campus that shares one IP address.
#' @noRd
ktv_jsdelivr <- function(u) {
  m <- regmatches(u, regexec("^https://raw\\.githubusercontent\\.com/([^/]+)/([^/]+)/([^/]+)/(.+)$", u))[[1]]
  if (length(m) != 5) return("")
  sprintf("https://cdn.jsdelivr.net/gh/%s/%s@%s/%s", m[2], m[3], m[4], m[5])
}

#' R code that removes stale install locks in the library
#'
#' A window closed in the middle of an install leaves `00LOCK-<pkg>` folders, and every later install
#' of that package then fails ("failed to lock directory"). Only folders older than 10 minutes, so
#' an install running right now in another window is left alone.
#' @noRd
ktv_unlock_line <- function(lib = "lib") {
  paste0(
    "for (lk in Sys.glob(file.path(", lib, ", '00LOCK*'))) ",
    "if (difftime(Sys.time(), file.mtime(lk), units = 'mins') > 10) unlink(lk, recursive = TRUE)"
  )
}
