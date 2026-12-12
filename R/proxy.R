# A proxy that does not answer
#
# A computer lab may set https_proxy / http_proxy for a proxy that no longer exists (or that
# only works inside another building). Every download then fails, and install.packages() only
# prints a long English warning. install.R checks the proxy first; the update does the same here.

#' The proxy environment variables, in the order libcurl uses them
#' @noRd
KTV_PROXY_VARS <- c("https_proxy", "HTTPS_PROXY", "http_proxy", "HTTP_PROXY")

#' Can this R reach CRAN without a proxy?
#' @noRd
ktv_direct_ok <- function() {
  tryCatch({
    curlGetHeaders("https://cloud.r-project.org/", timeout = 20L)
    TRUE
  }, error = function(e) {
    # R older than 4.3 has no timeout argument
    if (grepl("unused argument", conditionMessage(e))) {
      tryCatch({ curlGetHeaders("https://cloud.r-project.org/"); TRUE }, error = function(e) FALSE)
    } else FALSE
  })
}

#' A proxy address with any user name and password hidden (students send screenshots)
#' @noRd
ktv_mask_proxy <- function(p) sub("^([A-Za-z][A-Za-z0-9+.-]*://)?[^@/]*@", "\\1***@", p)

#' Does the proxy answer?
#'
#' Connecting is not enough: on Windows, R sometimes reports a connection to a local port where
#' nothing listens. An HTTP proxy must also answer a CONNECT request (with any status: 200, 403,
#' 407, 502 all mean a proxy is there). A SOCKS proxy only has to accept the connection.
#' @noRd
ktv_proxy_answers <- function(p, timeout = 5) {
  m <- regmatches(p, regexec(
    "^(?:[A-Za-z][A-Za-z0-9+.-]*://)?(?:[^@/]*@)?(\\[[^]/]+\\]|[^:/]+)(?::([0-9]+))?", p))[[1]]
  # An address this cannot read is left to libcurl
  if (length(m) != 3) return(TRUE)
  # Not blocking: on Linux and macOS a blocking read never returns (whatever its timeout) once
  # httpuv has listened in this R, for example after httpuv::randomPort() in kitverse_check()
  con <- tryCatch(suppressWarnings(socketConnection(gsub("^\\[|\\]$", "", m[2]),
                                                    if (nzchar(m[3])) as.integer(m[3]) else 80L,
                                                    open = "r+b", blocking = FALSE,
                                                    timeout = timeout)),
                  error = function(e) NULL)
  if (is.null(con)) return(FALSE)
  on.exit(try(close(con), silent = TRUE))
  if (grepl("^socks", p, ignore.case = TRUE)) return(TRUE)
  # A connection Windows only pretended to make fails here ("problem writing to connection")
  try(suppressWarnings(writeBin(charToRaw(paste0("CONNECT cloud.r-project.org:443 HTTP/1.1\r\n",
                                                 "Host: cloud.r-project.org:443\r\n\r\n")), con)),
      silent = TRUE)
  got <- raw(0)
  t0 <- Sys.time()
  repeat {
    got <- c(got, tryCatch(suppressWarnings(readBin(con, "raw", 5L - length(got))),
                           error = function(e) raw(0)))
    if (length(got) >= 5L || difftime(Sys.time(), t0, units = "secs") > timeout) break
    Sys.sleep(0.05)
  }
  length(got) > 0 && startsWith(rawToChar(got), "HTTP")
}

#' Check the proxy before an update
#'
#' When https_proxy / http_proxy names a proxy that does not answer, says so in Chinese. If CRAN
#' can be reached without it, the proxy variables are removed from this R (and the R processes it
#' starts) so the update goes ahead without it. Otherwise they are kept, and the returned note
#' (also kept in KITVERSE_PROXY_NOTE) is shown with the update's failure message.
#'
#' Runs once per process tree: KITVERSE_PROXY_CHECKED makes the R started by the update shortcut
#' skip it.
#' @param direct A function that says whether CRAN can be reached without a proxy.
#' @param timeout Seconds to wait for the proxy.
#' @return The note for the failure message ("" when there is nothing to say), invisibly.
#' @noRd
ktv_check_proxy <- function(direct = ktv_direct_ok, timeout = 5) {
  if (nzchar(Sys.getenv("KITVERSE_PROXY_CHECKED"))) {
    return(invisible(Sys.getenv("KITVERSE_PROXY_NOTE")))
  }
  Sys.setenv(KITVERSE_PROXY_CHECKED = "1")
  set <- Sys.getenv(KTV_PROXY_VARS)
  set <- set[nzchar(set)]
  if (length(set) == 0 || ktv_proxy_answers(set[[1]], timeout = timeout)) return(invisible(""))
  p <- ktv_mask_proxy(set[[1]])
  from <- if (identical(Sys.getenv("KITVERSE_PROXY_FROM"), "windows")) {
    # 原文：Windows 的 proxy 設定
    "Windows \u7684 proxy \u8a2d\u5b9a"
  } else {
    # 原文：環境變數 |
    paste0("\u74b0\u5883\u8b8a\u6578 ", names(set)[1])
  }
  # 原文：✖ 連不上 proxy | （ | ）
  ktv_say("\u2716 \u9023\u4e0d\u4e0a proxy ", p, "\uff08", from, "\uff09")
  saved <- Sys.getenv(KTV_PROXY_VARS, unset = NA)
  Sys.unsetenv(KTV_PROXY_VARS)
  if (isTRUE(direct())) {
    # 原文：  不經過 proxy 可以連上網路：這次更新先不用 proxy。
    ktv_say("  \u4e0d\u7d93\u904e proxy \u53ef\u4ee5\u9023\u4e0a\u7db2\u8def\uff1a\u9019\u6b21\u66f4\u65b0\u5148\u4e0d\u7528 proxy\u3002")
    return(invisible(""))
  }
  do.call(Sys.setenv, as.list(saved[!is.na(saved)]))
  # 原文：  不經過 proxy 也連不上網路。
  ktv_say("  \u4e0d\u7d93\u904e proxy \u4e5f\u9023\u4e0d\u4e0a\u7db2\u8def\u3002")
  # 原文：這台電腦設定的 proxy | （ | ）連不上：請確認 proxy 設定，或請電腦教室的管理者幫忙。
  note <- paste0("\u9019\u53f0\u96fb\u8166\u8a2d\u5b9a\u7684 proxy ", p, "\uff08", from,
                 "\uff09\u9023\u4e0d\u4e0a\uff1a\u8acb\u78ba\u8a8d proxy \u8a2d\u5b9a\uff0c",
                 "\u6216\u8acb\u96fb\u8166\u6559\u5ba4\u7684\u7ba1\u7406\u8005\u5e6b\u5fd9\u3002")
  Sys.setenv(KITVERSE_PROXY_NOTE = note)
  invisible(note)
}

#' Put environment variables back as they were (NA: was not set)
#' @noRd
ktv_restore_env <- function(old) {
  Sys.unsetenv(names(old)[is.na(old)])
  if (any(!is.na(old))) do.call(Sys.setenv, as.list(old[!is.na(old)]))
  invisible(TRUE)
}
