# KIT 研究工具：Windows 一鍵安裝
#
# 學員在「終端機」或「Windows PowerShell」（按 Win+X 打開）貼上這一行，按 Enter：
#
#   irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 | iex
#
# 它做三件事：
# 1. 優先透過 rig（R Installation Manager）管理與安裝最新版 R（支援 PowerShell 直接使用 rig run）；
#    若電腦已有夠新的 R 則不重裝；若 rig 下載或安裝失敗，自動降級改用 CRAN 官方安裝檔（舊的 R 留著不刪）
#    （如果 Windows 問「是否允許變更」，按「是」）；
# 2. 用這個 R 執行 kitverse 的 install.R：裝 kitverse 與它需要的套件（r-universe 已編譯好的版本，
#    不用 Rtools）、檢查這台電腦（真的開一次兩個 app）；
# 3. install.R 最後在桌面建捷徑（kitverse_shortcuts()）：兩個 app 各一個，雙擊就開，不需要 RStudio；
#    另一個「KIT 工具更新」雙擊就把套件更新到最新版。
#
# 再跑一次沒有關係：R 夠新就不會重裝，套件夠新就不會重抓。
#
# 環境變數（測試、離線用）：
#   KITVERSE_INSTALL_R=1     不管有沒有 R，都安裝最新版
#   KITVERSE_NO_RIG=1        跳過 rig，直接改用 CRAN 官方安裝檔（沒有系統管理員權限時自動跳過）
#   KITVERSE_RSCRIPT=…       直接指定要用的 Rscript.exe（電腦教室 R 裝在特殊位置時）
#   KITVERSE_INSTALL_URL=…   install.R 的位置（網址或本機路徑）
#   KITVERSE_REPO、KITVERSE_CRAN  套件庫的位置，install.R 會讀（見 install.R）

& {
  $ErrorActionPreference = 'Continue'
  $ProgressPreference = 'SilentlyContinue'   # Windows PowerShell 的下載進度條會讓下載慢很多
  # 受限語言模式（Constrained Language Mode，部分電腦教室）不允許設定這個，略過就好
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

  $cran = 'https://cloud.r-project.org/bin/windows/base'
  $installR = if ($env:KITVERSE_INSTALL_URL) { $env:KITVERSE_INSTALL_URL } else {
    'https://raw.githubusercontent.com/jiewenTsai/kitverse/main/install.R'
  }

  function Say($text, $color = 'White') { Write-Host $text -ForegroundColor $color }
  function Fail($text) {
    Say ''
    Say "✖ $text" 'Red'
    Say '  請把這個視窗的畫面截圖給工作坊助教。' 'Red'
  }

  # 這台電腦上所有的 R：登錄檔（R 安裝程式寫的「目前版本」）和常見的資料夾，新的版本在前。
  # 不先用登錄檔的：裝了好幾個 R 時，登錄檔可能還指著舊的（例如 4.5.3，資料夾裡有 4.6.2），
  # 開始功能表的 R 是新的，兩邊會各裝一份套件。kitsUI、kitJoin 的 scripts/find_r.ps1 用同一套規則。
  # 這台電腦上所有的 R：登錄檔（R 安裝程式寫的「目前版本」與每個版本子機碼，含 32 位元與 R64）、
  # PATH、常見的資料夾，新的版本在前。電腦教室常把 R 裝在 C:\R、D:\R、Program Files (x86)，
  # 或只登記在登錄檔裡；沒有系統管理員權限時，R 會裝在 %LOCALAPPDATA%\Programs\R。
  # 不先用登錄檔的「目前版本」：裝了好幾個 R 時，它可能還指著舊的。
  function Find-AllRscript {
    $dirs = @()
    foreach ($hive in 'HKCU:', 'HKLM:') {
      foreach ($sub in 'SOFTWARE\R-core\R', 'SOFTWARE\R-core\R64', 'SOFTWARE\WOW6432Node\R-core\R') {
        $key = "$hive\$sub"
        if (-not (Test-Path $key)) { continue }
        $p = (Get-ItemProperty $key -ErrorAction SilentlyContinue).InstallPath
        if ($p) { $dirs += $p }
        Get-ChildItem $key -ErrorAction SilentlyContinue | ForEach-Object {
          $q = (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).InstallPath
          if ($q) { $dirs += $q }
        }
      }
    }
    $roots = @("$env:ProgramFiles\R", "${env:ProgramFiles(x86)}\R", "$env:LOCALAPPDATA\Programs\R",
               "$env:USERPROFILE\Documents\R", 'C:\R', 'D:\R')
    foreach ($root in $roots) {
      if ($root -and (Test-Path $root)) {
        # 只看 R-4.5.3 這種資料夾（同一層可能有 bin 之類的別的資料夾）
        $dirs += Get-ChildItem $root -Directory -ErrorAction SilentlyContinue |
          Where-Object { $_.Name -match '^R-\d+\.\d+(\.\d+)?$' } |
          ForEach-Object { $_.FullName }
      }
    }
    # PATH 上的 Rscript（例如 IT 自訂的位置）：往上找到 R 的主資料夾
    $onPath = Get-Command Rscript.exe -ErrorAction SilentlyContinue
    if ($onPath -and $onPath.Source) {
      $d = Split-Path (Split-Path $onPath.Source -Parent) -Parent
      if ((Split-Path $d -Leaf) -eq 'bin') { $d = Split-Path $d -Parent }
      $dirs += $d
    }
    # 版本看資料夾名稱（R-4.6.2）；名稱看不出版本的（自訂的安裝位置）排最後
    $found = foreach ($d in ($dirs | Where-Object { $_ } | Select-Object -Unique)) {
      $exe = $null
      foreach ($c in (Join-Path $d 'bin\Rscript.exe'), (Join-Path $d 'bin\x64\Rscript.exe')) {
        if (Test-Path $c) { $exe = $c; break }
      }
      if ($exe) {
        $leaf = Split-Path $d -Leaf
        $v = if ($leaf -match '^R-(\d+\.\d+(\.\d+)?)$') { [version]$Matches[1] } else { [version]'0.0' }
        [pscustomobject]@{ Path = $exe; Version = $v }
      }
    }
    return @($found | Sort-Object Version -Descending | Select-Object -ExpandProperty Path -Unique)
  }

  # 真的跑得動嗎？電腦教室的 AppLocker / 軟體限制原則會擋住某些資料夾裡的程式
  # （例如使用者資料夾裡的 R）。擋住時回傳錯誤訊息，跑得動回傳 $null。
  function Test-RscriptRuns($rscript) {
    try {
      $out = & $rscript -e "cat('KIT_OK')" 2>&1 | Out-String
      if ($out -match 'KIT_OK') { return $null }
      if (-not $out) { $out = "結束代碼 $LASTEXITCODE" }
      return $out.Trim()
    } catch {
      return $_.Exception.Message
    }
  }

  $script:blockedR = @()
  function Find-Rscript {
    foreach ($r in (Find-AllRscript)) {
      $err = Test-RscriptRuns $r
      if (-not $err) { return $r }
      $script:blockedR += "$r：$err"
    }
    return $null
  }

  function Show-RDiagnosis {
    Say '  找過這些位置：登錄檔 R-core、PATH、Program Files\R、Program Files (x86)\R、' 'Yellow'
    Say '  %LOCALAPPDATA%\Programs\R、文件\R、C:\R、D:\R。' 'Yellow'
    foreach ($b in ($script:blockedR | Select-Object -Unique)) {
      Say "  找到但執行不了：$b" 'Yellow'
    }
    if ($script:blockedR -match '(?i)group policy|applocker|software restriction|系統管理員|已封鎖|blocked') {
      Say '  這台電腦的管理政策擋住了 R，請電腦教室管理者把 R 加入允許清單，或請他們幫忙安裝 R。' 'Yellow'
    }
    Say '  如果你知道 R 裝在哪裡，可以設定 KITVERSE_RSCRIPT 指到 Rscript.exe 再跑一次，例如：' 'Yellow'
    Say '    $env:KITVERSE_RSCRIPT = "D:\R\R-4.5.2\bin\Rscript.exe"' 'Yellow'
  }

  # 最舊可以用的 R：CRAN 的前一版（Old-release）的 x.y。r-universe 與 CRAN 只替最新版和前一版
  # 編好 Windows 的套件；更舊的 R 更新套件時要編譯（要 Rtools），學員的電腦沒有。連不上 CRAN 時用 4.2。
  function Get-MinimumR {
    try {
      $info = (Invoke-WebRequest 'https://cloud.r-project.org/src/base/VERSION-INFO.dcf' -UseBasicParsing -TimeoutSec 20).Content
      if ($info -match 'Old-release:\s*(\d+)\.(\d+)') { return "$($Matches[1]).$($Matches[2]).0" }
    } catch {}
    return '4.2.0'
  }

  function Get-RVersion($rscript) {
    return (& $rscript -e "cat(as.character(getRversion()))" 2>$null)
  }

  function Test-RNewEnough($rscript, $minimum) {
    $out = & $rscript -e "cat(getRversion() >= '$minimum' && getRversion() >= '4.2.0')" 2>$null
    return ($out -eq 'TRUE')
  }

  function Find-Rig {
    $cmd = Get-Command rig -ErrorAction SilentlyContinue
    if ($cmd -and (Test-Path $cmd.Source)) { return $cmd.Source }
    foreach ($cand in @(
      "$env:ProgramFiles\rig\rig.exe",
      "$env:ProgramFiles\rig\bin\rig.exe",
      "$env:LOCALAPPDATA\Programs\rig\rig.exe",
      "$env:USERPROFILE\scoop\shims\rig.exe"
    )) {
      if (Test-Path $cand) { return $cand }
    }
    return $null
  }

  function Refresh-RigPath($rigExe) {
    $extra = @()
    if ($rigExe) { $extra += (Split-Path $rigExe -Parent) }
    foreach ($d in @("$env:ProgramFiles\rig", "$env:ProgramFiles\rig\bin")) {
      if (Test-Path $d) { $extra += $d }
    }
    foreach ($d in ($extra | Select-Object -Unique)) {
      if ($env:Path -notlike "*$d*") { $env:Path = "$d;$env:Path" }
    }
  }

  function Test-IsAdmin {
    try {
      $id = [Security.Principal.WindowsIdentity]::GetCurrent()
      $pr = New-Object Security.Principal.WindowsPrincipal($id)
      return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
      return $false
    }
  }

  function Install-Rig {
    $arch = $env:PROCESSOR_ARCHITECTURE
    $file = if ($arch -eq 'ARM64') { 'rig-windows-arm64-latest.exe' } else { 'rig-windows-latest.exe' }
    $url = "https://github.com/r-lib/rig/releases/download/latest/$file"
    $exe = Join-Path $env:TEMP $file
    Say '== 安裝 rig（R 版本管理工具，讓 PowerShell 可直接使用 rig run）' 'Cyan'
    Say "   下載 $file"
    try {
      Invoke-WebRequest $url -OutFile $exe -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop
      if (-not (Test-Path $exe) -or (Get-Item $exe).Length -le 0) {
        throw '下載的 rig 安裝檔為空'
      }
      Say '   安裝中…'
      $p = Start-Process $exe -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-' -Wait -PassThru -ErrorAction Stop
      if ($p.ExitCode -ne 0) { throw "rig 安裝程式沒有完成（代碼 $($p.ExitCode)）" }
    } finally {
      Remove-Item $exe -ErrorAction SilentlyContinue
    }
    $rig = Find-Rig
    if (-not $rig) { throw 'rig 裝好了，但找不到 rig.exe' }
    Refresh-RigPath $rig
    return $rig
  }

  function Install-RWithRig($rig) {
    Say '== 透過 rig 安裝最新版 R 與 pak（約 2-5 分鐘；如果 Windows 問「是否允許變更」，請按「是」）' 'Cyan'
    if (Test-IsAdmin) {
      & $rig add release
      if ($LASTEXITCODE -ne 0) { throw "rig add release 沒有完成（代碼 $LASTEXITCODE）" }
    } else {
      $p = Start-Process $rig -ArgumentList 'add', 'release' -Verb RunAs -Wait -PassThru -ErrorAction Stop
      if ($p.ExitCode -ne 0) { throw "rig add release 沒有完成（代碼 $($p.ExitCode)）" }
    }
  }

  function Install-R {
    Say '== 從 CRAN 安裝 R（約 2-5 分鐘；如果 Windows 問「是否允許變更」，請按「是」）' 'Cyan'
    $page = (Invoke-WebRequest "$cran/release.html" -UseBasicParsing -ErrorAction Stop).Content
    if ($page -notmatch 'URL=(R-[0-9.]+-win\.exe)') { throw '在 CRAN 找不到 R 的安裝檔' }
    $file = $Matches[1]
    $exe = Join-Path $env:TEMP $file
    Say "   下載 $file"
    try {
      Invoke-WebRequest "$cran/$file" -OutFile $exe -UseBasicParsing -ErrorAction Stop
      Say '   安裝中…'
      $instArgs = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-')
      if (-not (Test-IsAdmin)) {
        # 沒有系統管理員權限（電腦教室常見）：只裝給自己，不跳「是否允許變更」，
        # 裝在 %LOCALAPPDATA%\Programs\R
        $instArgs += '/CURRENTUSER'
        Say '   （沒有系統管理員權限：只裝給目前的使用者）'
      }
      $p = Start-Process $exe -ArgumentList $instArgs -Wait -PassThru -ErrorAction Stop
      if ($p.ExitCode -ne 0) { throw "R 的安裝程式沒有完成（代碼 $($p.ExitCode)）" }
    } finally {
      Remove-Item $exe -ErrorAction SilentlyContinue
    }
  }

  Say ''
  Say '=== KIT 研究工具：安裝 ===' 'Cyan'

  # 0. rig：預設安裝以便在 PowerShell 使用 rig run；若下載/安裝失敗則自動降級改用 CRAN
  $rig = $null
  $isAdmin = Test-IsAdmin
  if (-not $env:KITVERSE_NO_RIG -and -not $isAdmin) {
    # rig 要系統管理員權限才裝得上；電腦教室的學生帳號按不了「是否允許變更」，直接改用只裝給自己的 R
    Say '  這個帳號沒有系統管理員權限：不裝 rig，需要時改裝只給自己用的 R。' 'Yellow'
  }
  if (-not $env:KITVERSE_NO_RIG -and $isAdmin) {
    $rig = Find-Rig
    if ($rig) {
      Refresh-RigPath $rig
      Say "✔ 已經有 rig：$rig" 'Green'
    } else {
      try {
        $rig = Install-Rig
        Say "✔ rig 已安裝：$rig" 'Green'
      } catch {
        Say "  rig 安裝未成功（$($_.Exception.Message)），自動改用 CRAN 官方安裝檔。" 'Yellow'
        $rig = $null
      }
    }
  }

  # 1. R：沒有，或比 CRAN 的前一版舊，就裝最新版（優先用 rig，失敗自動降級 CRAN；舊的 R 留著不刪）
  $minimum = Get-MinimumR
  $rscript = $null
  if ($env:KITVERSE_RSCRIPT) {
    if ((Test-Path $env:KITVERSE_RSCRIPT) -and -not (Test-RscriptRuns $env:KITVERSE_RSCRIPT)) {
      $rscript = $env:KITVERSE_RSCRIPT
    } else {
      Say "  KITVERSE_RSCRIPT 指的 $env:KITVERSE_RSCRIPT 不存在或執行不了，改用自動尋找。" 'Yellow'
    }
  }
  if (-not $rscript) { $rscript = Find-Rscript }
  if ($env:KITVERSE_RSCRIPT -and $rscript -eq $env:KITVERSE_RSCRIPT -and -not (Test-RNewEnough $rscript $minimum)) {
    Say "  KITVERSE_RSCRIPT 指的 R（$(Get-RVersion $rscript)）太舊，KIT 需要 $minimum 以上；改找或安裝新的 R。" 'Yellow'
    $rscript = Find-Rscript
  }
  if ($rscript -and -not $env:KITVERSE_INSTALL_R -and (Test-RNewEnough $rscript $minimum)) {
    Say "✔ 已經有 R $(Get-RVersion $rscript)：$rscript" 'Green'
    $count = (Find-AllRscript).Count
    if ($count -gt 1) { Say "  （這台電腦有 $count 個 R，用最新的這一個；桌面捷徑也會用它）" }
  } else {
    if ($rscript -and -not $env:KITVERSE_INSTALL_R) {
      Say "  這台電腦的 R（$(Get-RVersion $rscript)）太舊了：KIT 的套件需要 $minimum 以上。" 'Yellow'
      Say '  會另外裝最新版的 R；舊的 R 不會刪除，你其他的 R 程式照樣可以用。' 'Yellow'
    } elseif (-not $rscript) {
      Say '  這台電腦還沒有 R，現在幫你裝。' 'Yellow'
    }
    # 管理政策（AppLocker / 軟體限制原則）擋住了這台電腦上的 R：自己裝的 R 一樣會被擋，
    # 不要白白下載 90 MB 再失敗
    if ($script:blockedR -match '(?i)group policy|applocker|software restriction|系統管理員|已封鎖|blocked') {
      Show-RDiagnosis
      Fail '這台電腦的管理政策擋住了 R：請電腦教室管理者安裝 R 4.5 以上（或把 R 加入允許清單），再跑一次這個安裝指令。'
      return
    }
    $installed_ok = $false
    if ($rig) {
      try {
        Install-RWithRig $rig
        $installed_ok = $true
      } catch {
        Say "  rig 安裝 R 失敗（$($_.Exception.Message)），改用 CRAN 官方安裝檔…" 'Yellow'
      }
    }
    if (-not $installed_ok) {
      try { Install-R } catch {
        Show-RDiagnosis
        Fail "安裝 R 失敗：$($_.Exception.Message)"
        return
      }
    }
    $rscript = Find-Rscript
    if (-not $rscript -or -not (Test-RNewEnough $rscript $minimum)) {
      Show-RDiagnosis
      Fail 'R 裝好了，但找不到可以用的 Rscript.exe'
      return
    }
    Say "✔ R $(Get-RVersion $rscript) 已安裝：$rscript" 'Green'
  }

  # 2. 套件、檢查、桌面捷徑（install.R）
  Say ''
  Say '== 安裝 KIT 的套件（第一次約 3-10 分鐘，請不要關掉這個視窗）' 'Cyan'
  # R 的 libcurl 不會用 Windows 的 proxy 設定，PowerShell 會：install.R 先用 PowerShell 下載，
  # 再把 Windows 的 proxy 交給 R；有些校園網路擋憑證撤銷檢查，也讓 R 略過（只在查不到時）
  try {
    $probe = [Uri]'https://cloud.r-project.org/'
    $sysProxy = [Net.WebRequest]::GetSystemWebProxy().GetProxy($probe)
    if ($sysProxy -and $sysProxy.AbsoluteUri -ne $probe.AbsoluteUri -and -not $env:https_proxy) {
      $env:https_proxy = $sysProxy.AbsoluteUri
      $env:http_proxy = $sysProxy.AbsoluteUri
      $env:KITVERSE_PROXY_FROM = 'windows'   # install.R 說連不上時，說是 Windows 的設定
      Say "  使用 Windows 的 proxy：$($sysProxy.AbsoluteUri)"
    }
    # 檢查 app 能不能開時，R 要連本機（127.0.0.1）；這不能走 proxy，否則好的安裝會被當成失敗
    if ($env:https_proxy -or $env:http_proxy) {
      $np = @('localhost', '127.0.0.1', '::1')
      if ($env:no_proxy) { $np = @($env:no_proxy) + $np }
      $env:no_proxy = ($np -join ',')
    }
  } catch {}
  if (-not $env:R_LIBCURL_SSL_REVOKE_BEST_EFFORT) { $env:R_LIBCURL_SSL_REVOKE_BEST_EFFORT = 'TRUE' }

  $src = $installR
  $localInstall = $null
  # 暫存資料夾的路徑有中文等非 ASCII 字元時（中文使用者名稱），不經過命令列傳給 R，改由 R 直接下載
  # 中文使用者名稱的 TEMP 不能用時，改用公用資料夾（C:\Users\Public）等只有英文的路徑
  $dlDir = @($env:TEMP, $env:PUBLIC, 'C:\Users\Public', $env:ProgramData) |
    Where-Object { $_ -and ($_ -notmatch '[^\x00-\x7F]') -and (Test-Path -LiteralPath $_) } |
    Select-Object -First 1
  if ($installR -match '^https?://' -and $dlDir) {
    $localInstall = Join-Path $dlDir ('kitverse-install-' + [guid]::NewGuid().ToString('N') + '.R')
    # raw.githubusercontent.com 下載不到時（GitHub 限制同一個校園 IP 的流量），依序改用：
    # 最新 release 附的同一個檔案（main 一改就會更新），再來才是 jsDelivr（main 的副本可能舊好幾個小時）
    $urls = @($installR)
    if ($installR -eq 'https://raw.githubusercontent.com/jiewenTsai/kitverse/main/install.R') {
      $urls += 'https://github.com/jiewenTsai/kitverse/releases/latest/download/install.R'
    }
    $urls += $installR -replace '^https://raw\.githubusercontent\.com/([^/]+)/([^/]+)/([^/]+)/', 'https://cdn.jsdelivr.net/gh/$1/$2@$3/'
    try {
      $got = $false
      $lastErr = $null
      foreach ($u in ($urls | Select-Object -Unique)) {
        try {
          Invoke-WebRequest $u -OutFile $localInstall -UseBasicParsing -TimeoutSec 120 -ErrorAction Stop
          $got = $true
          break
        } catch { $lastErr = $_ }
      }
      if (-not $got) { throw $lastErr }
      $src = $localInstall
    } catch {
      Say "  用 PowerShell 下載 install.R 失敗（$($_.Exception.Message)），改由 R 直接下載。" 'Yellow'
      $localInstall = $null
    }
  }
  $src = $src -replace '\\', '/' -replace "'", "\'"
  & $rscript -e "source('$src', encoding = 'UTF-8')"
  $code = $LASTEXITCODE
  if ($localInstall) { Remove-Item $localInstall -ErrorAction SilentlyContinue }
  # install.R 的結束代碼：0 全部好了；2 有套件沒裝好或檢查有 ✖；3 都裝好了，但沒有建出桌面捷徑
  if ($code -eq 2) { Fail '有些套件沒有裝好，或電腦檢查有 ✖（看上面的紅字）。可以再貼一次安裝指令試試。'; return }
  if ($code -ne 0 -and $code -ne 3) { Fail '安裝套件時出了問題（看上面的紅字）'; return }

  Say ''
  Say '=== 完成 ===' 'Green'
  if ($code -eq 3) {
    Say '套件都裝好了，但沒有建出桌面捷徑（這台電腦可能擋住了 PowerShell 建捷徑）。' 'Yellow'
    Say "請開 R 輸入 kitsUI::run_kitsui() 或 kitJoin::run_kitjoin() 開啟 app；或截圖給助教。" 'Yellow'
  } else {
    Say '桌面上有四個捷徑：雙擊「KIT 量尺建構工具」或「KIT 資料處理工具」開啟 app，「KIT 工具更新」用來更新，「KIT 工具解除安裝」用來乾淨移除。' 'Green'
    Say '要更新時，雙擊桌面的「KIT 工具更新」（先關掉 app 的黑色視窗）。' 'Green'
    Say '使用時會有一個黑色視窗，app 開著時不要關它；關掉黑色視窗就會關閉 app。' 'Green'
  }
  if ($rig) {
    Say '進階使用：重開 PowerShell 後，可直接輸入 rig run 或 rig list 操作與管理 R。' 'Cyan'
  }
}
