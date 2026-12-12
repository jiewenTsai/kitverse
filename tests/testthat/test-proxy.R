# The proxy check before an update (the same check install.R makes before an install)

local_no_proxy <- function(..., .env = parent.frame()) {
  vars <- c(https_proxy = NA, HTTPS_PROXY = NA, http_proxy = NA, HTTP_PROXY = NA,
            KITVERSE_PROXY_CHECKED = NA, KITVERSE_PROXY_NOTE = NA, KITVERSE_PROXY_FROM = NA)
  withr::local_envvar(vars, .local_envir = .env)
  # Then the ones to set (on Windows HTTPS_PROXY = NA would also remove https_proxy)
  extra <- c(...)
  if (length(extra) > 0) withr::local_envvar(extra, .local_envir = .env)
}

# A port with nothing listening on it. Not httpuv::randomPort(): on Linux and macOS it leaves a
# listener of its own on the port in this R, and reading from that port then never returns
dead_port <- function() {
  for (i in 1:50) {
    port <- sample(20000:39999, 1)
    srv <- tryCatch(serverSocket(port), error = function(e) NULL)
    if (!is.null(srv)) {
      close(srv)
      return(port)
    }
  }
  skip("no free port")
}

test_that("no proxy: nothing is checked or said", {
  local_no_proxy()
  expect_silent(note <- ktv_check_proxy(direct = function() stop("must not be called")))
  expect_identical(note, "")
})

# A tiny HTTP proxy in another R: answers every request with 407 (a proxy is there)
local_fake_proxy <- function(.env = parent.frame()) {
  skip_if_not_installed("processx")
  port <- dead_port()
  code <- sprintf(paste0(
    "s <- serverSocket(%d); repeat { c <- socketAccept(s, blocking = TRUE, open = 'r+b'); ",
    "readBin(c, 'raw', 8L); ",
    "writeBin(charToRaw('HTTP/1.1 407 Proxy Authentication Required\\r\\n\\r\\n'), c); close(c) }"),
    port)
  px <- processx::process$new(file.path(R.home("bin"), "Rscript"), c("-e", code))
  withr::defer(px$kill(), envir = .env)
  p <- sprintf("http://127.0.0.1:%d", port)
  for (i in 1:50) {
    if (ktv_proxy_answers(p, timeout = 1)) break
    Sys.sleep(0.2)
  }
  p
}

test_that("a proxy that answers is kept and nothing is said", {
  p <- local_fake_proxy()
  expect_true(ktv_proxy_answers(p))
  local_no_proxy(https_proxy = p)
  expect_silent(note <- ktv_check_proxy(direct = function() stop("must not be called")))
  expect_identical(note, "")
  expect_identical(Sys.getenv("https_proxy"), p)
})

test_that("a port that accepts connections but is not a proxy does not count", {
  port <- dead_port()
  srv <- serverSocket(port)
  on.exit(close(srv))
  expect_false(ktv_proxy_answers(sprintf("http://127.0.0.1:%d", port), timeout = 1))
})

test_that("a port with nothing listening never counts (Windows sometimes says it connected)", {
  for (i in 1:5) expect_false(ktv_proxy_answers(sprintf("http://127.0.0.1:%d", dead_port()), timeout = 2))
})

test_that("a dead proxy is dropped when the internet can be reached without it", {
  p <- sprintf("http://student:secret@127.0.0.1:%d/", dead_port())
  local_no_proxy(https_proxy = p, HTTP_PROXY = p)
  msgs <- capture_messages(note <- ktv_check_proxy(direct = function() TRUE))
  expect_identical(note, "")
  expect_identical(unname(Sys.getenv(KTV_PROXY_VARS)), rep("", 4))
  out <- paste(msgs, collapse = "")
  expect_match(out, "http://***@127.0.0.1:", fixed = TRUE)
  expect_no_match(out, "secret", fixed = TRUE)
  expect_match(out, "https_proxy", fixed = TRUE)
})

test_that("a dead proxy is kept, with a note, when there is no internet without it either", {
  p <- sprintf("http://127.0.0.1:%d", dead_port())
  local_no_proxy(http_proxy = p, KITVERSE_PROXY_FROM = "windows")
  msgs <- capture_messages(note <- ktv_check_proxy(direct = function() FALSE))
  expect_identical(Sys.getenv("http_proxy"), p)
  expect_identical(Sys.getenv("https_proxy"), "")
  expect_match(note, p, fixed = TRUE)
  expect_match(note, "Windows", fixed = TRUE)
  expect_identical(Sys.getenv("KITVERSE_PROXY_NOTE"), note)
  expect_length(msgs, 2)
})

test_that("the R started by the update shortcut does not check again", {
  local_no_proxy(https_proxy = sprintf("http://127.0.0.1:%d", dead_port()),
                 KITVERSE_PROXY_CHECKED = "1", KITVERSE_PROXY_NOTE = "the note")
  expect_silent(note <- ktv_check_proxy(direct = function() stop("must not be called")))
  expect_identical(note, "the note")
})

test_that("an IPv6 proxy address is read, and its password hidden", {
  expect_identical(ktv_mask_proxy("http://u:pw@[::1]:8899/"), "http://***@[::1]:8899/")
  expect_identical(ktv_mask_proxy("u:pw@proxy.school.edu:3128"), "***@proxy.school.edu:3128")
  expect_identical(ktv_mask_proxy("http://proxy.school.edu:3128"), "http://proxy.school.edu:3128")
  expect_false(ktv_proxy_answers(sprintf("http://u:pw@[::1]:%d/", dead_port()), timeout = 2))
})

test_that("ktv_restore_env() puts set and unset variables back", {
  withr::local_envvar(c(KTV_TEST_A = "a", KTV_TEST_B = NA))
  old <- Sys.getenv(c("KTV_TEST_A", "KTV_TEST_B"), unset = NA)
  Sys.setenv(KTV_TEST_A = "changed", KTV_TEST_B = "new")
  ktv_restore_env(old)
  expect_identical(Sys.getenv("KTV_TEST_A"), "a")
  expect_identical(Sys.getenv("KTV_TEST_B", unset = NA), NA_character_)
})

test_that("the failure message of an update shows the proxy note", {
  out <- data.frame(pkg = "kits", why = "not installed")
  msgs <- capture_messages(ktv_print_update(out, "PROXY NOTE"))
  expect_true(any(grepl("PROXY NOTE", msgs, fixed = TRUE)))
  expect_false(any(grepl("PROXY NOTE", capture_messages(ktv_print_update(out[0, ], "PROXY NOTE")),
                         fixed = TRUE)))
})

test_that("the check still returns after httpuv has listened in this R (Linux, macOS)", {
  # kitverse_check() calls httpuv::randomPort(); a blocking socket read then never returned
  httpuv::randomPort()
  port <- dead_port()
  srv <- serverSocket(port)
  on.exit(close(srv))
  t0 <- Sys.time()
  expect_false(ktv_proxy_answers(sprintf("http://127.0.0.1:%d", port), timeout = 1))
  expect_lt(as.numeric(difftime(Sys.time(), t0, units = "secs")), 10)
})
