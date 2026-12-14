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

test_that("a KIT package counts as old only for a higher version, other packages keep R's rule", {
  # Since R 4.6.0 old.packages() also lists the same version when the repository built it later
  op <- cbind(Package = c("kits", "kitJoin", "kitmcp", "kitverse", "vctrs", "shiny"),
              LibPath = "lib",
              Installed = c("1.0.5", "1.1.8", "0.6.13", "1.0.20", "0.7.4", "1.15.0"),
              ReposVer = c("1.0.5", "1.1.9", "0.6.13", "1.0.21", "0.7.4", "1.16.0"))
  rownames(op) <- op[, "Package"]
  expect_equal(unname(ktv_old_kit_newer(op)[, "Package"]), c("kitJoin", "kitverse", "vctrs", "shiny"))
  # Versions compared as versions, not as text
  op2 <- cbind(Package = "kitsUI", LibPath = "lib", Installed = "1.0.9", ReposVer = "1.0.16")
  expect_equal(nrow(ktv_old_kit_newer(op2)), 1L)
  expect_null(ktv_old_kit_newer(NULL))
  expect_equal(nrow(ktv_old_kit_newer(op[0, , drop = FALSE])), 0L)
})

test_that("with R's real old.packages(), a KIT package rebuilt at the same version is not old", {
  skip_if(getRversion() < "4.6.0")   # older R compares versions only
  lib <- withr::local_tempdir()
  d <- file.path(lib, "kits")
  dir.create(file.path(d, "Meta"), recursive = TRUE)
  desc <- c(Package = "kits", Version = "1.0.5",
            Built = "R 4.6.2; ; 2026-12-10 03:00:00 UTC; windows")
  write.dcf(t(desc), file.path(d, "DESCRIPTION"))
  saveRDS(list(DESCRIPTION = desc), file.path(d, "Meta", "package.rds"))
  ip <- utils::installed.packages(lib.loc = lib)
  ap <- cbind(Package = "kits", Version = "1.0.5", Priority = NA, Depends = NA, Imports = NA,
              LinkingTo = NA, Suggests = NA, Enhances = NA, License = NA,
              License_is_FOSS = NA, License_restricts_use = NA, OS_type = NA, Archs = NA,
              MD5sum = NA, NeedsCompilation = NA, File = NA, Repository = "https://example.org",
              Built = "R 4.6.2; ; 2026-12-12 09:00:00 UTC; windows", Published = NA)
  rownames(ap) <- "kits"
  op <- utils::old.packages(lib.loc = lib, instPkgs = ip, available = ap)
  expect_equal(unname(op[, "Package"]), "kits")             # what R itself says
  expect_equal(nrow(ktv_old_kit_newer(op)), 0L)              # what the update now does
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

test_that("only 'pid seconds' lines count, old enough and without this R", {
  out <- c("  22724 900", "18548 900", "", "Get-CimInstance : Access denied", "123abc 5", "22724 900", "1636 20")
  expect_equal(ktv_parse_servers(out, older_than = 0, self = 18548L), c(1636L, 22724L))
  # A server started after the update began (20 s ago, update began 60 s ago) runs the new code
  expect_equal(ktv_parse_servers(out, older_than = 60, self = 18548L), 22724L)
  expect_equal(ktv_parse_servers(character(0)), integer(0))
  expect_equal(ktv_parse_servers(structure("powershell.exe was blocked", status = 1L)), integer(0))
})

test_that("ps elapsed times become seconds", {
  expect_equal(ktv_etime_seconds("05:07"), 307)
  expect_equal(ktv_etime_seconds("02:05:07"), 7507)
  expect_equal(ktv_etime_seconds("3-02:05:07"), 3 * 86400 + 7507)
  expect_true(is.na(ktv_etime_seconds("ELAPSED")))
  expect_true(is.na(ktv_etime_seconds(NA_character_)))
})

test_that("old kitmcp servers are listed with how to stop them", {
  expect_false(suppressMessages(ktv_say_old_mcp(integer(0))))
  msgs <- testthat::capture_messages(ktv_say_old_mcp(c(22724L, 18548L)))
  expect_true(any(grepl("22724, 18548", msgs, fixed = TRUE)))
  expect_true(any(grepl("tools::pskill(c(22724, 18548))", msgs, fixed = TRUE)))
  expect_true(any(grepl("2 kitmcp servers still run the code from before the update", msgs, fixed = TRUE)))
})

test_that("on Unix the servers come from ps, with how long they have run", {
  testthat::local_mocked_bindings(
    ktv_ps_lines = function() c("  101  1-00:00:05 /usr/lib/R/bin/exec/R --no-echo --no-restore -e kitmcp::kit_mcp_serve()",
                                "  104       00:10 /usr/lib/R/bin/exec/R --no-echo --no-restore -e kitmcp::kit_mcp_serve()",
                                "  102     01:00:00 /usr/bin/zsh", "  103 05:00 R -e kitsUI::run_kitsui()")
  )
  expect_equal(ktv_mcp_servers(sysname = "Linux"), c(101L, 104L))
  expect_equal(ktv_mcp_servers(older_than = 60, sysname = "Linux"), 101L)
})

test_that("on Windows the servers come from PowerShell", {
  testthat::local_mocked_bindings(ktv_run_ps = function(lines) {
    expect_true(any(grepl("kit_mcp_serve", lines, fixed = TRUE)))
    expect_true(any(grepl("CreationDate", lines, fixed = TRUE)))
    c("22724 3600", "18548 3600", "1636 10")
  })
  expect_equal(ktv_mcp_servers(older_than = 120, sysname = "Windows"), c(18548L, 22724L))
})

test_that("kitverse_update() stops old kitmcp servers only when it installed kitmcp", {
  seen <- NULL
  run <- function(pkgs) {
    testthat::local_mocked_bindings(
      kitverse_requirements = function(...) data.frame(pkg = "kits", min = NA, have = "1.0", ok = TRUE, why = ""),
      kitverse_release = function(...) data.frame(pkg = pkgs, version = "9.9.9", tag = "kit-test"),
      ktv_behind_release = function(...) if (is.null(seen)) pkgs else character(0),
      ktv_foreign_built = function(...) character(0),
      ktv_from_release = function(release, repos, pkgs) pkgs,
      ktv_bundle_install = function(pkgs, ...) seen <<- pkgs,
      # Listed once before stopping; gone when listed again
      ktv_mcp_servers = function(older_than = 0, ...) {
        seen <<- c(seen, "listed")
        if (sum(seen == "listed") == 1) 4242L else integer(0)
      },
      ktv_pskill = function(pids) { seen <<- c(seen, paste("stop", pids)); TRUE }
    )
    # TESTTHAT stays "true": kitverse_update() must not register kitmcp in the real AI tools here
    expect_identical(Sys.getenv("TESTTHAT"), "true")
    testthat::capture_messages(kitverse_update())
  }
  msgs <- run("kitmcp")
  expect_true("stop 4242" %in% seen)
  expect_true(any(grepl("Stopped 1 kitmcp server running the code from before the update", msgs, fixed = TRUE)))
  expect_false(any(grepl("tools::pskill", msgs, fixed = TRUE)))
  seen <- NULL
  msgs <- run("kits")
  expect_false("listed" %in% seen)
})

test_that("old servers are stopped; one that stays is listed with how to stop it", {
  killed <- NULL
  testthat::local_mocked_bindings(
    ktv_pskill = function(pids) { killed <<- pids; TRUE },
    ktv_mcp_servers = function(...) c(18548L, 99L)   # 18548 would not stop; 99 is a new server
  )
  msgs <- testthat::capture_messages(gone <- ktv_restart_old_mcp(c(22724L, 18548L), wait = 0))
  expect_equal(killed, c(22724L, 18548L))
  expect_equal(gone, 22724L)
  expect_true(any(grepl("Stopped 1 kitmcp server ", msgs, fixed = TRUE)))
  expect_true(any(grepl("tools::pskill(c(18548))", msgs, fixed = TRUE)))
  expect_false(any(grepl("99", msgs, fixed = TRUE)))
  expect_equal(ktv_restart_old_mcp(integer(0)), integer(0))
})

test_that("options(kitverse.stop_old_mcp = FALSE) only lists the old servers", {
  withr::local_options(kitverse.stop_old_mcp = FALSE)
  testthat::local_mocked_bindings(ktv_pskill = function(pids) stop("must not stop anything"))
  msgs <- testthat::capture_messages(gone <- ktv_restart_old_mcp(c(22724L), wait = 0))
  expect_equal(gone, integer(0))
  expect_true(any(grepl("tools::pskill(c(22724))", msgs, fixed = TRUE)))
})

test_that("a real process with kit_mcp_serve in its command line is found and stopped", {
  skip_on_cran()
  skip_if_not_installed("processx")
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  # Not a kitmcp server: an R that only has the name in its command line and waits
  px <- processx::process$new(rscript, c("-e", "kit_mcp_serve <- 1; Sys.sleep(120)"))
  on.exit(px$kill(), add = TRUE)
  Sys.sleep(3)
  expect_true(px$get_pid() %in% ktv_mcp_servers(older_than = 1))
  msgs <- testthat::capture_messages(gone <- ktv_restart_old_mcp(px$get_pid()))
  expect_equal(gone, px$get_pid())
  px$wait(5000)
  expect_false(px$is_alive())
  expect_false(px$get_pid() %in% ktv_mcp_servers())
})
