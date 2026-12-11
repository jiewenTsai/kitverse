#!/usr/bin/env bash
# KIT 研究工具：macOS、Ubuntu 一鍵安裝
#
# 打開「終端機」（macOS：按 Command+空白鍵，輸入 Terminal；Ubuntu：按 Ctrl+Alt+T），
# 貼上這一行，按 Enter：
#
#   macOS：  curl -fsSL https://raw.githubusercontent.com/jiewenTsai/kitverse/main/unix/install.sh | bash
#   Ubuntu： wget -qO- https://raw.githubusercontent.com/jiewenTsai/kitverse/main/unix/install.sh | bash
#
# （Ubuntu 預設沒有 curl，所以用 wget；兩行做的事一樣。）
#
# 它做的事和 Windows 的 windows/install.ps1 一樣：
# 1. 優先透過 rig（R Installation Manager）管理與安裝最新版 R（支援終端機直接使用 rig run）；
#    若電腦已有夠新且非 Homebrew source-only 的 R 則不重裝；若 rig 下載或安裝失敗，自動降級改用
#    macOS CRAN 官方安裝檔或 Ubuntu CRAN apt 套件庫，並裝好套件需要的系統函式庫。
#    這一步會問一次電腦的密碼（輸入時畫面不會顯示）；
# 2. 用這個 R 執行 kitverse 的 install.R：裝 kitverse 與它需要的套件（已編譯好的版本：
#    macOS 從 r-universe，Ubuntu 從 Posit Package Manager）、檢查這台電腦；
# 3. install.R 最後在桌面建捷徑（kitverse_shortcuts()）：兩個 app 各一個，雙擊就開；
#    另一個「KIT 工具更新」雙擊就把套件更新到最新版。
#
# 再跑一次沒有關係：R 夠新就不會重裝，套件夠新就不會重抓。
#
# 環境變數（測試、離線用）：
#   KITVERSE_INSTALL_R=1     不管有沒有 R，都安裝最新版
#   KITVERSE_NO_RIG=1        跳過 rig，直接改用 CRAN 官方安裝檔／apt
#   KITVERSE_INSTALL_URL=…   install.R 的位置（網址或本機路徑）
#   KITVERSE_REPO、KITVERSE_CRAN  套件庫的位置，install.R 會讀（見 install.R）

# 整個腳本包在函式裡：用 curl … | bash 時，下載不完整的腳本不會只執行一半
main() {
  set -u
  local cran='https://cloud.r-project.org'
  local install_r_url="${KITVERSE_INSTALL_URL:-https://raw.githubusercontent.com/jiewenTsai/kitverse/main/install.R}"
  local os
  os="$(uname -s)"

  say() { printf '%b\n' "$1"; }
  green() { say "\033[32m$1\033[0m"; }
  yellow() { say "\033[33m$1\033[0m"; }
  cyan() { say "\033[36m$1\033[0m"; }
  fail() {
    say ''
    say "\033[31m✖ $1\033[0m"
    say "\033[31m  請把這個視窗的畫面截圖給工作坊助教。\033[0m"
    exit 1
  }
  # 下載到標準輸出：有 curl 用 curl，沒有用 wget（Ubuntu 預設沒有 curl）
  fetch() {
    if command -v curl >/dev/null 2>&1; then curl -fsSL "$@"
    else wget -qO- "$@"; fi
  }
  # 下載成檔案：fetch_to <網址> <檔案>
  fetch_to() {
    if command -v curl >/dev/null 2>&1; then curl -fsSL "$1" -o "$2"
    else wget -qO "$2" "$1"; fi
  }
  # 需要管理員權限的指令：已經是 root（例如容器裡）就直接跑，否則用 sudo（會問密碼）
  as_root() {
    if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi
  }

  # R 在哪裡：macOS 先找 CRAN 的 R（R.framework，套件有編好的版本），再找 PATH 上的 Rscript
  # （可能是 Homebrew 的 R）與 rig 裝的版本
  find_rscript() {
    local c
    for c in /Library/Frameworks/R.framework/Resources/bin/Rscript \
             /usr/local/bin/Rscript \
             "$(command -v Rscript 2>/dev/null || true)" \
             /usr/bin/Rscript /opt/R/current/bin/Rscript; do
      if [ -n "$c" ] && [ -x "$c" ]; then echo "$c"; return 0; fi
    done
    return 1
  }

  # 最舊可以用的 R：CRAN 的前一版（Old-release）的 x.y。r-universe 與 CRAN 只替最新版和前一版
  # 編好 macOS 的套件；更舊的 R 更新套件時要編譯（要 Xcode）。連不上 CRAN 時用 4.2。
  minimum_r() {
    local v
    v="$(fetch "$cran/src/base/VERSION-INFO.dcf" 2>/dev/null |
         sed -n 's/^Old-release:[[:space:]]*\([0-9]*\.[0-9]*\).*/\1/p')"
    if [ -n "$v" ]; then echo "$v.0"; else echo '4.2.0'; fi
  }

  r_version() { "$1" -e 'cat(as.character(getRversion()))' 2>/dev/null; }
  # macOS 上 Homebrew 的 R 沒有編好的套件（pkgType 是 source）：每個套件都要編譯，RTMB 就要十幾分鐘
  r_source_only() {
    [ "$os" = 'Darwin' ] && [ "$("$1" -e 'cat(.Platform$pkgType)' 2>/dev/null)" = 'source' ]
  }
  r_new_enough() {
    [ "$("$1" -e "cat(getRversion() >= '$2' && getRversion() >= '4.2.0')" 2>/dev/null)" = 'TRUE' ]
  }

  find_rig() {
    local c
    for c in "$(command -v rig 2>/dev/null || true)" /usr/local/bin/rig /opt/homebrew/bin/rig; do
      if [ -n "$c" ] && [ -x "$c" ]; then echo "$c"; return 0; fi
    done
    return 1
  }

  install_rig_mac() {
    local arch file tmp
    arch="$(uname -m)"
    if [ "$arch" = 'arm64' ]; then file='rig-latest-macOS-arm64.pkg'; else file='rig-latest-macOS-x86_64.pkg'; fi
    tmp="/tmp/$file"
    cyan "== 安裝 rig（R 版本管理工具，讓終端機可直接使用 rig run；若詢問密碼請輸入，輸入時畫面不會顯示）"
    say "   下載 $file"
    fetch_to "https://github.com/r-lib/rig/releases/download/latest/$file" "$tmp" || return 1
    say '   安裝中…'
    if ! as_root installer -pkg "$tmp" -target /; then
      rm -f "$tmp"
      return 1
    fi
    rm -f "$tmp"
    find_rig >/dev/null
  }

  install_rig_linux() {
    local arch file tmp
    arch="$(uname -m)"
    if [ "$arch" = 'aarch64' ] || [ "$arch" = 'arm64' ]; then
      file='rig-linux-arm64-latest.tar.gz'
    else
      file='rig-linux-x86_64-latest.tar.gz'
    fi
    tmp="/tmp/$file"
    cyan "== 安裝 rig（R 版本管理工具，讓終端機可直接使用 rig run；若詢問密碼請輸入，輸入時畫面不會顯示）"
    say "   下載 $file"
    fetch_to "https://github.com/r-lib/rig/releases/download/latest/$file" "$tmp" || return 1
    say '   安裝中…'
    if ! as_root tar -xzf "$tmp" -C /usr/local; then
      rm -f "$tmp"
      return 1
    fi
    rm -f "$tmp"
    find_rig >/dev/null
  }

  install_ubuntu_syslibs() {
    export DEBIAN_FRONTEND=noninteractive
    as_root apt-get update -qq || return 1
    as_root apt-get install -y -qq --no-install-recommends \
      ca-certificates curl gnupg lsb-release \
      libcurl4-openssl-dev libssl-dev libxml2-dev libfontconfig1-dev libfreetype6-dev \
      libharfbuzz-dev libfribidi-dev libpng-dev libjpeg-dev libtiff-dev libuv1-dev xdg-utils >/dev/null
  }

  install_r_with_rig() {
    local rig_bin="$1"
    cyan "== 透過 rig 安裝最新版 R 與 pak（約 2-5 分鐘）"
    as_root "$rig_bin" add release || return 1
    if [ "$os" = 'Linux' ]; then
      say '   安裝套件需要的系統函式庫…'
      install_ubuntu_syslibs || yellow '   （提醒：系統函式庫安裝有警示，後續 kitverse_check() 會再檢查）'
    fi
    return 0
  }

  install_r_mac() {
    local arch pkg file
    arch="$(uname -m)"
    # CRAN 的 macOS 頁面連到最新版的安裝檔：Apple 晶片是 …-arm64.pkg，Intel 是 …-x86_64.pkg
    if [ "$arch" = 'arm64' ]; then pkg='arm64'; else pkg='x86_64'; fi
    file="$(fetch "$cran/bin/macosx/" |
            grep -o "href=\"[^\"]*R-[0-9.]*-$pkg\.pkg\"" | head -n 1 | sed 's/^href="//; s/"$//')"
    [ -n "$file" ] || fail '在 CRAN 找不到 macOS 的 R 安裝檔'
    cyan "== 安裝 R（約 2-5 分鐘；請輸入這台電腦的密碼，輸入時畫面不會顯示）"
    say "   下載 $(basename "$file")"
    fetch_to "$cran/bin/macosx/$file" "/tmp/$(basename "$file")" || fail '下載 R 的安裝檔失敗'
    say '   安裝中…'
    as_root installer -pkg "/tmp/$(basename "$file")" -target / || fail 'R 的安裝程式沒有完成'
    rm -f "/tmp/$(basename "$file")"
  }

  install_r_ubuntu() {
    local codename id
    id="$(. /etc/os-release && echo "${ID:-}")"
    codename="$(. /etc/os-release && echo "${VERSION_CODENAME:-${UBUNTU_CODENAME:-}}")"
    cyan "== 安裝 R（約 2-5 分鐘；請輸入這台電腦的密碼，輸入時畫面不會顯示）"
    export DEBIAN_FRONTEND=noninteractive
    as_root apt-get update -qq || fail 'apt-get update 失敗（檢查網路）'
    as_root apt-get install -y -qq --no-install-recommends ca-certificates curl gnupg lsb-release >/dev/null ||
      fail '安裝 curl、gnupg 失敗'
    if [ "$id" = 'ubuntu' ] && [ -n "$codename" ]; then
      # CRAN 的 Ubuntu 套件庫（最新版的 R），金鑰見 cloud.r-project.org/bin/linux/ubuntu
      curl -fsSL "$cran/bin/linux/ubuntu/marutter_pubkey.asc" |
        as_root tee /etc/apt/trusted.gpg.d/cran_ubuntu_key.asc >/dev/null || fail '下載 CRAN 的金鑰失敗'
      echo "deb $cran/bin/linux/ubuntu $codename-cran40/" |
        as_root tee /etc/apt/sources.list.d/cran-r.list >/dev/null
      as_root apt-get update -qq || fail 'apt-get update 失敗（CRAN 的套件庫）'
    fi
    # 套件（Posit Package Manager 編好的版本）執行時需要的系統函式庫
    as_root apt-get install -y -qq --no-install-recommends r-base r-base-dev \
      libcurl4-openssl-dev libssl-dev libxml2-dev libfontconfig1-dev libfreetype6-dev \
      libharfbuzz-dev libfribidi-dev libpng-dev libjpeg-dev libtiff-dev libuv1-dev xdg-utils >/dev/null ||
      fail '用 apt 安裝 R 失敗'
  }

  say ''
  cyan '=== KIT 研究工具：安裝 ==='

  case "$os" in
    Darwin) ;;
    Linux) [ -f /etc/os-release ] || fail '這個安裝程式支援 Ubuntu（與 Debian）；其他 Linux 請先自己裝 R，再在 R 裡執行 install.R' ;;
    *) fail "不支援的系統：$os（Windows 請用 windows/install.ps1）" ;;
  esac

  # 0. rig：預設安裝以便在終端機使用 rig run；若下載/安裝失敗則自動降級改用 CRAN
  local rig_bin=''
  if [ -z "${KITVERSE_NO_RIG:-}" ]; then
    rig_bin="$(find_rig || true)"
    if [ -n "$rig_bin" ]; then
      green "✔ 已經有 rig：$rig_bin"
    else
      if [ "$os" = 'Darwin' ]; then
        install_rig_mac || yellow '  rig 安裝未成功，自動改用 CRAN 官方安裝檔。'
      else
        install_rig_linux || yellow '  rig 安裝未成功，自動改用 CRAN apt 套件庫。'
      fi
      rig_bin="$(find_rig || true)"
      if [ -n "$rig_bin" ]; then
        green "✔ rig 已安裝：$rig_bin"
      fi
    fi
  fi

  # 1. R：沒有，或比 CRAN 的前一版舊，就裝最新版（優先用 rig，失敗自動降級 CRAN）
  local minimum rscript
  minimum="$(minimum_r)"
  rscript="$(find_rscript || true)"
  if [ -n "$rscript" ] && [ -z "${KITVERSE_INSTALL_R:-}" ] && r_new_enough "$rscript" "$minimum" &&
     ! r_source_only "$rscript"; then
    green "✔ 已經有 R $(r_version "$rscript")：$rscript"
  else
    if [ -n "$rscript" ] && [ -z "${KITVERSE_INSTALL_R:-}" ] && r_source_only "$rscript"; then
      yellow "  這台電腦的 R 是 Homebrew 裝的（$rscript）：它沒有編好的套件，每個套件都要編譯，安裝和更新會很久。"
      yellow '  現在另外裝 CRAN 的 R（Homebrew 的 R 不會動），桌面捷徑會用 CRAN 的 R。'
    elif [ -n "$rscript" ] && [ -z "${KITVERSE_INSTALL_R:-}" ]; then
      yellow "  這台電腦的 R（$(r_version "$rscript")）太舊了：KIT 的套件需要 $minimum 以上，現在幫你裝新版。"
    elif [ -z "$rscript" ]; then
      yellow '  這台電腦還沒有 R，現在幫你裝。'
    fi
    local rig_r_ok=0
    if [ -n "$rig_bin" ]; then
      if install_r_with_rig "$rig_bin"; then
        rig_r_ok=1
      else
        yellow '  rig 安裝 R 失敗，改用 CRAN 官方安裝方式…'
      fi
    fi
    if [ "$rig_r_ok" -eq 0 ]; then
      if [ "$os" = 'Darwin' ]; then install_r_mac; else install_r_ubuntu; fi
    fi
    rscript="$(find_rscript || true)"
    if [ -z "$rscript" ] || ! r_new_enough "$rscript" "$minimum" || r_source_only "$rscript"; then
      fail 'R 裝好了，但找不到可以用的 Rscript'
    fi
    green "✔ R $(r_version "$rscript") 已安裝：$rscript"
  fi

  # 2. 套件、檢查、桌面捷徑（install.R）。標準輸入接到終端機（不是這個腳本）
  say ''
  cyan '== 安裝 KIT 的套件（第一次約 3-10 分鐘，請不要關掉這個視窗）'
  # install.R 的結束代碼：0 全部好了；2 有套件沒裝好或檢查有 ✖；3 都裝好了，但沒有建出桌面捷徑
  local code=0
  "$rscript" -e "source('$install_r_url')" </dev/null || code=$?
  case "$code" in
    0|3) ;;
    2) fail '有些套件沒有裝好，或電腦檢查有 ✖（看上面的紅字）。可以再貼一次安裝指令試試' ;;
    *) fail '安裝套件時出了問題（看上面的紅字）' ;;
  esac

  say ''
  green '=== 完成 ==='
  yellow '上面的檢查表全部是 ✔ 就好了；有 ✖ 的話，照它寫的做，或截圖給助教。'
  if [ "$code" = 3 ]; then
    yellow '套件都裝好了，但沒有建出桌面捷徑：請在 R 執行 kitsUI::run_kitsui() 或 kitJoin::run_kitjoin() 開啟 app。'
  else
    green '桌面上有四個捷徑：雙擊「KIT 量尺建構工具」或「KIT 資料處理工具」開啟 app，「KIT 工具更新」用來更新，「KIT 工具解除安裝」用來乾淨移除。'
  fi
  green '要更新時，雙擊桌面的「KIT 工具更新」（先關掉 app 的終端機視窗）。'
  green '使用時會有一個終端機視窗，app 開著時不要關它；關掉這個視窗就會關閉 app。'
  if [ -n "$rig_bin" ]; then
    cyan '進階使用：重開終端機後，可直接輸入 rig run 或 rig list 操作與管理 R。'
  fi
  if [ "$os" = 'Linux' ]; then
    yellow 'Ubuntu 的桌面捷徑第一次要按右鍵，選「允許啟動」（Allow Launching）。'
  fi
}

main "$@"
