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

# A stand-in for kitverse_requirements(): kits is too old until `fixed()` says it is installed
fake_req <- function(fixed) function(...) {
  ok <- fixed()
  data.frame(pkg = "kits", min = "1.0.0", have = if (ok) "1.0.0" else "0.35.0", ok = ok,
             why = if (ok) "" else "too old (0.35.0; needs 1.0.0 or later)", stringsAsFactors = FALSE)
}

test_that("kitverse_update() installs KIT packages older than the release even without all = TRUE", {
  got <- character(0)
  testthat::local_mocked_bindings(
    kitverse_requirements = function(...) data.frame(pkg = "kits", min = NA, have = "1.0", ok = TRUE, why = ""),
    kitverse_release = function(...) data.frame(pkg = "kits", version = "9.9.9", tag = "kit-test"),
    ktv_behind_release = function(...) if (length(got) == 0) "kits" else character(0),
    ktv_foreign_built = function(...) character(0),
    ktv_from_release = function(release, repos, pkgs) pkgs,
    ktv_bundle_install = function(pkgs, ...) got <<- c(got, pkgs),
    ktv_install = function(pkgs, ...) got <<- c(got, pkgs)
  )
  res <- suppressMessages(kitverse_update(all = FALSE))
  expect_equal(got, "kits")
  expect_true(attr(res, "complete"))
})

test_that("a package that did not install is tried again in the same update", {
  n <- 0
  testthat::local_mocked_bindings(
    kitverse_requirements = fake_req(function() n >= 2),
    kitverse_release = function(...) NULL,
    ktv_foreign_built = function(...) character(0),
    ktv_install = function(pkgs, ...) n <<- n + 1
  )
  msgs <- testthat::capture_messages(res <- kitverse_update())
  expect_equal(n, 2)
  expect_true(attr(res, "complete"))
  expect_true(any(grepl("Trying again: 1 package: kits", msgs)))
  expect_true(any(grepl("up to date", msgs)))
})

test_that("a package that never installs is tried twice, then listed with what to do", {
  n <- 0
  testthat::local_mocked_bindings(
    kitverse_requirements = fake_req(function() FALSE),
    kitverse_release = function(...) NULL,
    ktv_foreign_built = function(...) character(0),
    ktv_install = function(pkgs, ...) n <<- n + 1
  )
  msgs <- testthat::capture_messages(res <- kitverse_update(rounds = 4))
  expect_equal(n, 2)
  expect_false(attr(res, "complete"))
  expect_true(any(grepl("1 package did not update", msgs)))
  expect_true(any(grepl("kits: too old", msgs)))
  # 原文：請關掉所有 KIT app 的黑色視窗
  expect_true(any(grepl("\u95dc\u6389\u6240\u6709 KIT app", msgs)))
})

test_that("CRAN packages are installed before the KIT packages from the release", {
  order <- character(0)
  testthat::local_mocked_bindings(
    kitverse_requirements = function(...) data.frame(pkg = c("ragg", "kitsUI"), min = c("1.0", "1.0.0"),
                                                     have = c(NA, "0.9.9"), ok = FALSE, why = "x"),
    kitverse_release = function(...) NULL,
    ktv_foreign_built = function(...) character(0),
    ktv_from_release = function(release, repos, pkgs) intersect(pkgs, "kitsUI"),
    ktv_bundle_install = function(pkgs, ...) order <<- c(order, paste("release", pkgs)),
    ktv_install = function(pkgs, ...) order <<- c(order, paste("cran", pkgs))
  )
  suppressMessages(kitverse_update(rounds = 1))
  expect_equal(order, c("cran ragg", "release kitsUI"))
})

test_that("a KIT package comes from the release first, then from r-universe", {
  got <- character(0)
  testthat::local_mocked_bindings(
    kitverse_requirements = fake_req(function() FALSE),
    kitverse_release = function(...) data.frame(pkg = "kits", version = "1.0.0", tag = "kit-test"),
    ktv_behind_release = function(...) "kits",
    ktv_foreign_built = function(...) character(0),
    ktv_from_release = function(release, repos, pkgs) pkgs,
    ktv_repo_is_newer = function(...) TRUE,
    ktv_bundle_install = function(pkgs, ...) got <<- c(got, paste("release", pkgs)),
    ktv_install = function(pkgs, ...) got <<- c(got, paste("r-universe", pkgs))
  )
  msgs <- testthat::capture_messages(kitverse_update(rounds = 4))
  expect_equal(got, c("release kits", "r-universe kits"))
  expect_true(any(grepl("Trying r-universe for: kits", msgs)))
})

test_that("the r-universe fallback never installs an older version than the one installed", {
  got <- character(0)
  testthat::local_mocked_bindings(
    kitverse_requirements = fake_req(function() FALSE),
    kitverse_release = function(...) data.frame(pkg = "kits", version = "1.0.0", tag = "kit-test"),
    ktv_behind_release = function(...) "kits",
    ktv_foreign_built = function(...) character(0),
    ktv_from_release = function(release, repos, pkgs) pkgs,
    ktv_repo_is_newer = function(...) FALSE,
    ktv_bundle_install = function(pkgs, ...) got <<- c(got, paste("release", pkgs)),
    ktv_install = function(pkgs, ...) got <<- c(got, paste("r-universe", pkgs))
  )
  msgs <- testthat::capture_messages(res <- kitverse_update(rounds = 4))
  expect_equal(got, "release kits")
  expect_false(attr(res, "complete"))
  expect_true(any(grepl("r-universe has no newer version of kits", msgs)))
})

test_that("ktv_repo_is_newer() compares the repository with the installed version", {
  testthat::local_mocked_bindings(ktv_repo_version = function(pkg, repos) c(a = "1.1", b = "1.0", c = NA)[[pkg]],
                                  ktv_installed_version = function(pkg, lib.loc) c(a = "1.0", b = "1.0", c = "1.0")[[pkg]])
  expect_true(ktv_repo_is_newer("a", NULL))
  expect_false(ktv_repo_is_newer("b", NULL))
  expect_false(ktv_repo_is_newer("c", NULL))
})

test_that("ktv_update_result() lists packages behind the KIT release too", {
  req <- data.frame(pkg = "bslib", min = "0.11.0", have = "0.10.0", ok = FALSE,
                    why = "too old (0.10.0; needs 0.11.0 or later)", stringsAsFactors = FALSE)
  rel <- data.frame(pkg = "kitverse", version = "99.0.0", tag = "kit-test", stringsAsFactors = FALSE)
  out <- ktv_update_result(req, rel)
  expect_equal(out$pkg, c("bslib", "kitverse"))
  expect_match(out$why[2], "the KIT release kit-test has 99.0.0")
  expect_equal(nrow(ktv_update_result(req[0, ], NULL)), 0)
})

test_that("ktv_load_all() loads every function of kitverse", {
  expect_true(ktv_load_all())
})

test_that("only the copy R loads counts as old (an older copy in R's own library is skipped)", {
  user <- withr::local_tempdir()
  sys <- withr::local_tempdir()
  for (d in c(file.path(user, c("a", "b")), file.path(sys, c("a", "c")))) {
    dir.create(d)
    writeLines("Package: x", file.path(d, "DESCRIPTION"))
  }
  # a: new in the user library, old in R's; b: old in the user library; c: only in R's, old
  op <- cbind(Package = c("a", "b", "c"), LibPath = c(sys, user, sys))
  rownames(op) <- op[, "Package"]
  expect_equal(ktv_old_loaded(op, c(user, sys)), c("b", "c"))
  expect_equal(ktv_old_loaded(NULL, c(user, sys)), character())
  expect_equal(ktv_old_loaded(op[0, , drop = FALSE], c(user, sys)), character())
})

test_that("old packages are compared with the pre-built versions where R installs those", {
  expect_equal(ktv_old_type("mac.binary.big-sur-arm64"), "binary")
  expect_equal(ktv_old_type("win.binary"), "binary")
  expect_equal(ktv_old_type("source"), "source")
})

test_that("the window an app runs in: black on Windows, Terminal elsewhere; no Next line under Rscript", {
  # 原文：黑色視窗 | 終端機視窗
  expect_equal(ktv_app_window(TRUE), "黑色視窗")
  expect_equal(ktv_app_window(FALSE), "終端機視窗")
  msgs <- testthat::capture_messages(ktv_print_update(data.frame(pkg = character(), why = character())))
  expect_false(any(grepl("Next:", msgs, fixed = TRUE)))   # tests run non-interactively, like Rscript
})
