test_that("ktv_shortcut_ps() makes a shortcut per app, one for updating, and one for uninstalling, all running this R's Rscript", {
  ps <- ktv_shortcut_ps(ktv_shortcut_apps(), rscript = "C:/Program Files/R/R-4.6.2/bin/x64/Rscript.exe")
  expect_match(ps[3], "GetFolderPath('Desktop')", fixed = TRUE)
  expect_equal(sum(grepl("CreateShortcut", ps, fixed = TRUE)), 4)
  # Saved under an ASCII name, then renamed (Chinese names fail on an English Windows)
  expect_equal(sum(ps == "$l = $sh.CreateShortcut($tmp)"), 4)
  expect_equal(sum(grepl("^Move-Item -LiteralPath \\$tmp", ps)), 4)
  expect_true("try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}" %in% ps)
  expect_true("$l.TargetPath = 'C:\\Program Files\\R\\R-4.6.2\\bin\\x64\\Rscript.exe'" %in% ps)
  expect_true(any(startsWith(ps, "$l.Arguments = '-e \"tryCatch(kitsUI::run_kitsui(), error = function(e)")))
  expect_true(any(startsWith(ps, "$l.Arguments = '-e \"tryCatch(kitJoin::run_kitjoin(), error = function(e)")))
  expect_true(any(startsWith(ps, "$l.Arguments = '-e \"tryCatch(kitverse:::ktv_shortcut_update(), error = function(e)")))
  expect_true(any(startsWith(ps, "$l.Arguments = '-e \"tryCatch(kitverse:::ktv_shortcut_uninstall(), error = function(e)")))
  expect_true(exists("ktv_shortcut_update", mode = "function"))
  expect_true(exists("ktv_shortcut_uninstall", mode = "function"))
  # 檔名是工具的中文名稱：KIT 量尺建構工具、KIT 資料處理工具
  expect_true(any(grepl("KIT \u91cf\u5c3a\u5efa\u69cb\u5de5\u5177.lnk", ps, fixed = TRUE)))
  expect_true(any(grepl("KIT \u8cc7\u6599\u8655\u7406\u5de5\u5177.lnk", ps, fixed = TRUE)))
  # KIT 工具更新、KIT 工具解除安裝
  expect_true(any(grepl("KIT \u5de5\u5177\u66f4\u65b0.lnk", ps, fixed = TRUE)))
  expect_true(any(grepl("KIT \u5de5\u5177\u89e3\u9664\u5b89\u88dd.lnk", ps, fixed = TRUE)))
  expect_true(any(grepl("Rgui.exe,0", ps, fixed = TRUE)))
})

test_that("ktv_shortcut_ps() quotes paths for PowerShell and can use another folder", {
  ps <- ktv_shortcut_ps(ktv_shortcut_apps(), rscript = "C:/Users/O'Brien/R/bin/Rscript.exe",
                        dir = "D:/kit shortcuts")
  expect_equal(ps[3], "$dir = 'D:\\kit shortcuts'")
  expect_true("$l.TargetPath = 'C:\\Users\\O''Brien\\R\\bin\\Rscript.exe'" %in% ps)
})

test_that("ktv_write_utf8_bom() writes a BOM and UTF-8 with Windows line ends", {
  f <- tempfile(fileext = ".ps1")
  ktv_write_utf8_bom(c("a", "\u5de5\u5177"), f)
  bytes <- readBin(f, "raw", 100)
  expect_equal(bytes[1:3], as.raw(c(0xef, 0xbb, 0xbf)))
  expect_equal(rawToChar(bytes[-(1:3)]), enc2native("a\r\n\u5de5\u5177\r\n"))
})

test_that("kitverse_shortcuts() makes launchers on macOS and Linux", {
  skip_on_os("windows")
  skip_on_cran()
  dir <- withr::local_tempdir()
  withr::local_envvar(XDG_DATA_HOME = withr::local_tempdir())
  expect_message(res <- kitverse_shortcuts(dir), "\u2714")
  expect_length(res, 4)
  expect_true(all(file.exists(res)))
})

test_that("macOS .command files run this R's Rscript, quoted for the shell", {
  dir <- withr::local_tempdir()
  made <- ktv_shortcuts_mac(ktv_shortcut_apps(windows = FALSE), "/Users/O'Brien/R/bin/Rscript", dir)
  expect_equal(basename(made), paste0(c("KIT \u91cf\u5c3a\u5efa\u69cb\u5de5\u5177",
                                        "KIT \u8cc7\u6599\u8655\u7406\u5de5\u5177",
                                        "KIT \u5de5\u5177\u66f4\u65b0",
                                        "KIT \u5de5\u5177\u89e3\u9664\u5b89\u88dd"), ".command"))
  lines <- readLines(made[1], encoding = "UTF-8")
  expect_equal(lines[1], "#!/bin/bash")
  expect_equal(lines[4], "'/Users/O'\\''Brien/R/bin/Rscript' -e 'kitsUI::run_kitsui()'")
  skip_on_os("windows")
  expect_equal(file.info(made[1])$mode, as.octmode("755"))
})

test_that("Linux .desktop launchers quote Exec and also go to the application menu", {
  dir <- withr::local_tempdir()
  menu <- withr::local_tempdir()
  withr::local_envvar(XDG_DATA_HOME = menu)
  made <- ktv_shortcuts_linux(ktv_shortcut_apps(windows = FALSE), "/opt/R 4.6/bin/Rscript", dir)
  expect_equal(basename(made), c("kit-kitsui.desktop", "kit-kitjoin.desktop", "kit-update.desktop", "kit-uninstall.desktop"))
  expect_true(all(file.exists(file.path(menu, "applications", basename(made)))))
  lines <- readLines(made[3], encoding = "UTF-8")
  expect_true("Exec=\"/opt/R 4.6/bin/Rscript\" -e \"kitverse:::ktv_shortcut_update()\"" %in% lines)
  expect_true("Terminal=true" %in% lines)
  expect_match(lines[grepl("^Comment=", lines)], "\u7d42\u7aef\u6a5f\u8996\u7a97")
})

test_that("the install line fits the system", {
  expect_match(ktv_install_line("Windows")$command, "^irm .*/windows/install.ps1 \\| iex$")
  expect_match(ktv_install_line("Darwin")$command, "^curl -fsSL .*/unix/install.sh \\| bash$")
  expect_match(ktv_install_line("Linux")$command, "^wget -qO- .*/unix/install.sh \\| bash$")
})

test_that("ktv_remove_shortcuts_ps() targets all 4 KIT shortcuts and ktv_uninstall_packages() covers all 6 KIT packages", {
  ps <- ktv_remove_shortcuts_ps(dir = "D:/kit shortcuts")
  expect_equal(ps[3], "$dir = 'D:\\kit shortcuts'")
  expect_equal(sum(grepl("Remove-Item -LiteralPath \\$p -Force", ps)), 4)
  expect_true(any(grepl("KIT \u5de5\u5177\u89e3\u9664\u5b89\u88dd.lnk", ps, fixed = TRUE)))
  expect_setequal(
    ktv_uninstall_packages(),
    c("kitmcp", "kitverse", "kitsUI", "kitJoin", "kits", "kitDesign")
  )
})

test_that("Windows shortcuts show errors and wait instead of closing at once", {
  g <- ktv_guard_expr("stop('boom')")
  expect_silent(parse(text = g))
  expect_match(g, "readLines(file('stdin'), n = 1)", fixed = TRUE)
  expect_false(grepl('"', g, fixed = TRUE))  # goes inside -e "..."
})

test_that("ktv_base64() matches the standard encoding", {
  expect_identical(ktv_base64(charToRaw("Man is")), "TWFuIGlz")
  expect_identical(ktv_base64(charToRaw("ab")), "YWI=")
  expect_identical(ktv_base64(charToRaw("a")), "YQ==")
  expect_identical(ktv_base64(raw(0)), "")
})

test_that("the .cmd fallback writes launchers that run this R with the guarded call", {
  d <- withr::local_tempdir()
  made <- ktv_shortcuts_cmd(ktv_shortcut_apps(windows = TRUE), rscript = "C:/R/100%/bin/Rscript.exe", dir = d)
  expect_length(made, 4L)
  txt <- rawToChar(readBin(made[1], "raw", 1e4))
  expect_match(txt, "chcp 65001", fixed = TRUE)
  expect_match(txt, '"C:\\R\\100%%\\bin\\Rscript.exe" -e "tryCatch(', fixed = TRUE)
  expect_match(txt, "if errorlevel 1 pause", fixed = TRUE)
})
