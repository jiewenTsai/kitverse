test_that("only a Mac or Windows R without pre-built packages is source-only", {
  expect_true(ktv_source_only_r("Darwin", "source"))
  expect_false(ktv_source_only_r("Darwin", "mac.binary.big-sur-arm64"))
  expect_false(ktv_source_only_r("Linux", "source"))
})

test_that("packages built by another R on a Mac are found", {
  lib <- withr::local_tempdir()
  make <- function(pkg, built) {
    dir.create(file.path(lib, pkg))
    write.dcf(data.frame(Package = pkg, Version = "1.0", Built = built),
              file.path(lib, pkg, "DESCRIPTION"))
  }
  make("cranpkg", "R 4.5.3; aarch64-apple-darwin20; 2026-11-01 10:00:00 UTC; unix")
  make("brewpkg", "R 4.5.3; aarch64-apple-darwin24.4.0; 2026-11-01 10:00:00 UTC; unix")
  make("rpkg", "R 4.5.3; ; 2026-11-01 10:00:00 UTC; unix")
  pkgs <- c("cranpkg", "brewpkg", "rpkg", "missing")
  expect_equal(ktv_foreign_built(pkgs, lib, "aarch64-apple-darwin20", "Darwin", FALSE), "brewpkg")
  expect_length(ktv_foreign_built(pkgs, lib, "aarch64-apple-darwin20", "Darwin", TRUE), 0)
  expect_length(ktv_foreign_built(pkgs, lib, "x86_64-pc-linux-gnu", "Linux", FALSE), 0)
})

test_that("kitverse_update() installs KIT packages older than the release even without all = TRUE", {
  got <- character(0)
  testthat::local_mocked_bindings(
    kitverse_requirements = function(...) data.frame(pkg = "kits", ok = TRUE, why = ""),
    kitverse_release = function(...) data.frame(pkg = "kits", version = "9.9.9"),
    ktv_behind_release = function(...) "kits",
    ktv_foreign_built = function(...) character(0),
    ktv_bundle_needed = function(release, repos, pkgs) pkgs,
    ktv_bundle_install = function(pkgs, ...) got <<- c(got, pkgs),
    ktv_install = function(pkgs, ...) got <<- c(got, pkgs),
    kitverse_pandoc = function(...) invisible(NULL)
  )
  suppressMessages(kitverse_update(all = FALSE))
  expect_equal(got, "kits")
})
