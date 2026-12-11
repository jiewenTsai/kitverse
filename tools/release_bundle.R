# Publish a KIT release: the five KIT packages as source tarballs in one GitHub release of kitverse
#
#   Rscript tools/release_bundle.R                  # tag kit-<today>
#   Rscript tools/release_bundle.R kit-2026.12.08   # this tag
#   Rscript tools/release_bundle.R --if-changed     # only when a version on main changed
#   Rscript tools/release_bundle.R --dry-run        # build and list, publish nothing
#
# The GitHub Action .github/workflows/kit-release.yaml runs it with --if-changed, so a new version
# pushed to main of any KIT repository becomes a KIT release without anyone running this by hand.
# By hand: run it in the kitverse folder after the versions to ship are pushed to GitHub (main of
# each repository). It needs git, the GitHub CLI (gh, logged in, or GH_TOKEN set) and R. It
# 1. clones main of kitDesign, kits, kitJoin, kitsUI and kitverse and builds each with R CMD build;
# 2. creates the GitHub release <tag> of jiewenTsai/kitverse with the five tarballs (a tag that is
#    taken gets .2, .3, ...), and puts the same files on the branch kit-release
#    (raw.githubusercontent.com, which more computers reach);
# 3. writes bundle/kit-bundle.dcf (package, version, download addresses, what it needs).
# Then commit and push bundle/kit-bundle.dcf (the Action does this itself): from that moment
# install.R, kitverse_update(), kitverse_check() and run.bat of kitsUI and kitJoin take the KIT
# packages from this release.

args <- commandArgs(trailingOnly = TRUE)
dry_run <- "--dry-run" %in% args
if_changed <- "--if-changed" %in% args
args <- args[!grepl("^--", args)]
tag <- if (length(args) >= 1) args[1] else format(Sys.Date(), "kit-%Y.%m.%d")
owner <- "jiewenTsai"
pkgs <- c("kitDesign", "kits", "kitJoin", "kitsUI", "kitmcp", "kitverse")
if (!file.exists("DESCRIPTION") || read.dcf("DESCRIPTION", "Package")[1, 1] != "kitverse") {
  stop("Run this in the kitverse folder.", call. = FALSE)
}
# In GitHub Actions: GH_TOKEN (or GITHUB_TOKEN) lets git push to the kit-release branch
token <- Sys.getenv("GH_TOKEN", Sys.getenv("GITHUB_TOKEN"))

# Outputs for the GitHub Action (released=true/false, tag=...)
gha_output <- function(name, value) {
  out <- Sys.getenv("GITHUB_OUTPUT")
  if (nzchar(out)) cat(name, "=", value, "\n", file = out, append = TRUE, sep = "")
}

# --if-changed: compare the versions on main (raw.githubusercontent.com, not the API) with the
# current list; stop when they are the same
if (if_changed) {
  on_main <- vapply(pkgs, function(p) {
    u <- sprintf("https://raw.githubusercontent.com/%s/%s/main/DESCRIPTION", owner, p)
    con <- url(u)
    on.exit(close(con))
    read.dcf(con, fields = "Version")[1, 1]
  }, character(1))
  listed <- if (file.exists("bundle/kit-bundle.dcf")) {
    d <- read.dcf("bundle/kit-bundle.dcf", fields = c("Package", "Version"))
    stats::setNames(d[, "Version"], d[, "Package"])[pkgs]
  } else stats::setNames(rep(NA_character_, length(pkgs)), pkgs)
  changed <- is.na(listed) | listed != on_main
  if (!any(changed)) {
    cat("The KIT release is current (", paste(pkgs, on_main, collapse = ", "), ")\n", sep = "")
    gha_output("released", "false")
    quit(save = "no", status = 0)
  }
  cat("Changed on main: ", paste(pkgs[changed], listed[changed], "->", on_main[changed],
                                 collapse = ", "), "\n", sep = "")
}

work <- file.path(tempdir(), "kit-release")
dir.create(work, recursive = TRUE, showWarnings = FALSE)
# Never print the token (git and gh errors repeat the command line)
hide <- function(x) if (nzchar(token)) gsub(token, "***", x, fixed = TRUE) else x
run <- function(cmd, args, wd = NULL) {
  old <- if (!is.null(wd)) setwd(wd)
  on.exit(if (!is.null(old)) setwd(old))
  status <- system2(cmd, args)
  if (!identical(status, 0L)) stop(hide(paste(cmd, paste(args, collapse = " "), "failed")), call. = FALSE)
}

rows <- lapply(pkgs, function(p) {
  src <- file.path(work, p)
  unlink(src, recursive = TRUE)
  run("git", c("clone", "--quiet", "--depth", "1", sprintf("https://github.com/%s/%s", owner, p), src))
  run(file.path(R.home("bin"), "R"), c("CMD", "build", "--no-build-vignettes", "--no-manual", p),
      wd = work)
  d <- read.dcf(file.path(src, "DESCRIPTION"), fields = c("Version", "Depends", "Imports", "LinkingTo"))
  file <- sprintf("%s_%s.tar.gz", p, d[1, "Version"])
  if (!file.exists(file.path(work, file))) stop("R CMD build did not make ", file, call. = FALSE)
  needs <- paste(stats::na.omit(d[1, c("Depends", "Imports", "LinkingTo")]), collapse = ", ")
  needs <- gsub("\\s+", " ", needs)
  data.frame(Package = p, Version = d[1, "Version"], Needs = needs,
             file = file.path(work, file), stringsAsFactors = FALSE)
})
rel <- do.call(rbind, rows)

# A tag that is taken (a second release on the same day) gets .2, .3, ...
tag_taken <- function(t) {
  identical(suppressWarnings(system2("gh", c("release", "view", t, "--repo",
                                             paste0(owner, "/kitverse")),
                                     stdout = FALSE, stderr = FALSE)), 0L)
}
if (!dry_run) {
  base <- tag
  n <- 1
  while (tag_taken(tag)) {
    n <- n + 1
    tag <- paste0(base, ".", n)
  }
}
rel$Tag <- tag
rel$URL <- sprintf("https://github.com/%s/kitverse/releases/download/%s/%s", owner, tag,
                   basename(rel$file))

# The double-click installer for Windows rides along with every release, so
# https://github.com/<owner>/kitverse/releases/latest/download/KIT-install.bat always works
bat <- file.path(work, "KIT-install.bat")
file.copy("windows/install.bat", bat, overwrite = TRUE)
raw <- sprintf("https://raw.githubusercontent.com/%s/kitverse/main", owner)
notes <- paste0(
  "KIT release ", tag, ": ", paste(rel$Package, rel$Version, collapse = ", "), ".\n\n",
  "Install or update everything:\n\n",
  "- Windows: download KIT-install.bat below and double-click it, or in PowerShell: `irm ", raw,
  "/windows/install.ps1 | iex`\n",
  "- macOS (Terminal): `curl -fsSL ", raw, "/unix/install.sh | bash`\n",
  "- Ubuntu (Terminal): `wget -qO- ", raw, "/unix/install.sh | bash`\n",
  "- In R: `source(\"", raw, "/install.R\")`\n\n",
  "The installers, the update shortcut and run.bat of kitsUI and kitJoin take the KIT packages ",
  "from these files first."
)

if (dry_run) {
  cat("Dry run: would create the release ", tag, " with\n",
      paste0("  ", basename(c(rel$file, bat)), collapse = "\n"), "\n", sep = "")
} else {
  run("gh", c("release", "create", tag, rel$file, bat, "--repo", paste0(owner, "/kitverse"),
              "--title", shQuote(paste("KIT release", tag)), "--notes", shQuote(notes)))

  # The same files on the branch kit-release, served by raw.githubusercontent.com: some Windows
  # computers cannot open github.com's release downloads from R ("SSL connect error"; github.com
  # uses a newer Sectigo root those computers' R does not know), but they do reach
  # raw.githubusercontent.com. The branch keeps one commit with only the current files.
  branch_dir <- file.path(work, "kit-release-branch")
  unlink(branch_dir, recursive = TRUE)
  dir.create(branch_dir)
  file.copy(rel$file, branch_dir)
  writeLines(paste0("KIT release ", tag, ": ", paste(basename(rel$file), collapse = ", ")),
             file.path(branch_dir, "README.md"))
  run("git", c("init", "--quiet", "-b", "kit-release"), wd = branch_dir)
  run("git", c("add", "."), wd = branch_dir)
  run("git", c("-c", "user.name=kitverse", "-c", "user.email=kitverse@users.noreply.github.com",
               "commit", "--quiet", "-m", shQuote(paste("KIT release", tag))), wd = branch_dir)
  remote <- if (nzchar(token)) {
    sprintf("https://x-access-token:%s@github.com/%s/kitverse", token, owner)
  } else sprintf("https://github.com/%s/kitverse", owner)
  run("git", c("push", "--quiet", "--force", remote, "kit-release"), wd = branch_dir)
}
rel$Mirror <- rel$URL
rel$URL <- sprintf("https://raw.githubusercontent.com/%s/kitverse/kit-release/%s", owner,
                   basename(rel$file))

out <- if (dry_run) file.path(work, "kit-bundle.dcf") else "bundle/kit-bundle.dcf"
dir.create(dirname(out), showWarnings = FALSE)
write.dcf(rel[, c("Tag", "Package", "Version", "URL", "Mirror", "Needs")], out, width = 1000)
# The list also as a release file: github.com/<owner>/kitverse/releases/latest/download/kit-bundle.dcf
# is always the newest, when raw.githubusercontent.com is limited and jsDelivr still has an old copy
if (!dry_run) {
  run("gh", c("release", "upload", tag, out, "--clobber", "--repo", paste0(owner, "/kitverse")))
}
gha_output("released", if (dry_run) "false" else "true")
gha_output("tag", tag)
if (dry_run) {
  cat("The list would be:\n")
  writeLines(readLines(out))
} else {
  cat("Release ", tag, " created. Now commit and push bundle/kit-bundle.dcf:\n",
      "  git add bundle/kit-bundle.dcf && git commit -m 'KIT release ", tag, "' && git push\n",
      sep = "")
}
