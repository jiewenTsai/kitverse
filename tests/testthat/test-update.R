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
