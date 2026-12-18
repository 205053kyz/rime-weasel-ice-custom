<#
.SYNOPSIS
    一键拉取上游依赖（雾凇拼音、万象语法模型、萌娘百科、中文维基百科）并部署本定制版 Rime 小狼毫配置。
.DESCRIPTION
    本仓库仅托管精简的自研配置与 Lua 插件。在新设备上克隆本仓库后，运行本脚本即可：
    1. 从 GitHub 拉取最新上游雾凇拼音 (iDvel/rime-ice) 核心词库与基础配置（保留本仓库定制覆盖文件）；
    2. 拉取最新万象简体中文语法模型 (amzxyz/rime-wanxiang-data: wanxiang-lts-zh-hans.gram)；
    3. 拉取并清洗萌娘百科 (outloudvi/mw2fcitx) 游戏/二次元词典与中文维基百科 (felixonmars/fcitx5-pinyin-zhwiki) 学术词典；
    4. 自动调用小狼毫 WeaselDeployer /deploy 完成编译并重启 WeaselServer。
.PARAMETER UserDataDir
    Rime 用户数据目录路径，默认自动使用本脚本上层仓库目录。
.PARAMETER WeaselDir
    小狼毫安装目录（可选，不填时自动从注册表 HKLM\SOFTWARE\WOW6432Node\Rime\Weasel 读取）。
.PARAMETER SkipGrammar
    跳过下载 366 MB 的万象语法模型（若本地已存在可跳过）。
#>
[CmdletBinding()]
param(
    [string]$UserDataDir = (Split-Path -Parent $PSScriptRoot),
    [string]$WeaselDir = '',
    [switch]$SkipGrammar
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Net.Http

$handler = New-Object System.Net.Http.HttpClientHandler
$handler.AllowAutoRedirect = $true
$http = New-Object System.Net.Http.HttpClient($handler)
$http.Timeout = [TimeSpan]::FromMinutes(20)
$http.DefaultRequestHeaders.Add('User-Agent', 'Rime-Custom-Setup/1.0')

function Download-File {
    param([string]$Url, [string]$Dest)
    Write-Host "[Download] $Url -> $Dest" -ForegroundColor Cyan
    $parent = Split-Path -Parent $Dest
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    $resp = $http.GetAsync($Url, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).Result
    $resp.EnsureSuccessStatusCode() | Out-Null
    $inStream = $resp.Content.ReadAsStreamAsync().Result
    $outStream = [System.IO.File]::Create($Dest)
    try {
        $inStream.CopyTo($outStream)
    } finally {
        $outStream.Dispose()
        $inStream.Dispose()
        $resp.Dispose()
    }
    $mb = [math]::Round((Get-Item $Dest).Length / 1MB, 2)
    Write-Host "[OK] Saved $Dest ($mb MB)" -ForegroundColor Green
}

function Clean-RimeDict {
    param([string]$Path, [string]$DictName, [int]$MaxLen)
    Write-Host "[Clean] Filtering $DictName (pure Simplified CJK, len 2..$MaxLen)..." -ForegroundColor Cyan
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $tmp = "$Path.clean"
    $sr = New-Object System.IO.StreamReader($Path, [System.Text.Encoding]::UTF8)
    $sw = New-Object System.IO.StreamWriter($tmp, $false, $utf8NoBom)
    $sw.WriteLine("# Rime dictionary")
    $sw.WriteLine("# encoding: utf-8")
    $sw.WriteLine("---")
    $sw.WriteLine("name: $DictName")
    $sw.WriteLine("version: `"$(Get-Date -Format 'yyyy-MM-dd')`"")
    $sw.WriteLine("sort: by_weight")
    $sw.WriteLine("...")
    $inBody = $false
    $total = 0
    $kept = 0
    $rxWord = [regex]("^[\u4e00-\u9fff]{2,$MaxLen}$")
    $rxCode = [regex]'^[a-z]+( [a-z]+)*$'
    try {
        while ($null -ne ($line = $sr.ReadLine())) {
            if (-not $inBody) {
                if ($line.Trim() -eq '...') { $inBody = $true }
                continue
            }
            $total++
            $parts = $line.Split("`t")
            if ($parts.Length -ge 2) {
                $w = $parts[0].Trim()
                $c = $parts[1].Trim()
                if ($rxWord.IsMatch($w) -and $rxCode.IsMatch($c)) {
                    $sw.WriteLine("$w`t$c`t1")
                    $kept++
                }
            }
        }
    } finally {
        $sr.Dispose()
        $sw.Dispose()
    }
    Move-Item -Path $tmp -Destination $Path -Force
    Write-Host "[OK] $DictName kept $kept / $total entries" -ForegroundColor Green
}

try {
    $tempDir = Join-Path $env:TEMP "rime_custom_setup_$(Get-Random)"
    New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

    # 1. 拉取上游雾凇拼音基础文件（保留本仓库定制配置与自研 Lua）
    $iceZip = Join-Path $tempDir "rime-ice.zip"
    Download-File 'https://github.com/iDvel/rime-ice/archive/refs/heads/main.zip' $iceZip
    Expand-Archive -Path $iceZip -DestinationPath $tempDir -Force
    $iceSrc = Join-Path $tempDir "rime-ice-main"

    $keepFiles = @(
        'default.yaml',
        'weasel.yaml',
        'rime_ice.schema.yaml',
        'radical_pinyin.schema.yaml',
        'radical_pinyin.dict.yaml',
        'symbols_v.yaml'
    )
    foreach ($f in $keepFiles) {
        $srcFile = Join-Path $iceSrc $f
        if (Test-Path $srcFile) {
            Copy-Item -Path $srcFile -Destination (Join-Path $UserDataDir $f) -Force
        }
    }

    # 复制上游必需目录（cn_dicts、opencc 及活跃 Lua 依赖）
    foreach ($dir in @('cn_dicts', 'opencc')) {
        $srcDir = Join-Path $iceSrc $dir
        if (Test-Path $srcDir) {
            Copy-Item -Path $srcDir -Destination $UserDataDir -Recurse -Force
        }
    }
    $neededLua = @(
        'corrector.lua', 'select_character.lua', 'date_translator.lua',
        'convert_ar_num_to_zh.lua', 'lunar.lua', 'lunar.db',
        'number_translator.lua', 'calc_translator.lua', 'force_gc.lua',
        'v_filter.lua', 'pin_cand_filter.lua', 'long_word_filter.lua', 'search.lua'
    )
    $luaDst = Join-Path $UserDataDir 'lua'
    New-Item -ItemType Directory -Force -Path $luaDst | Out-Null
    foreach ($lf in $neededLua) {
        $srcLua = Join-Path (Join-Path $iceSrc 'lua') $lf
        if (Test-Path $srcLua) {
            Copy-Item -Path $srcLua -Destination (Join-Path $luaDst $lf) -Force
        }
    }

    # 2. 拉取并清洗萌娘百科（游戏/二次元）与中文维基百科（学术/专业术语）
    $mgRel = Invoke-RestMethod -Uri 'https://api.github.com/repos/outloudvi/mw2fcitx/releases/latest' -Headers @{'User-Agent'='Rime-Custom-Setup'}
    $mgUrl = ($mgRel.assets | Where-Object { $_.name -eq 'moegirl.dict.yaml' } | Select-Object -First 1).browser_download_url
    if ($mgUrl) {
        $mgDest = Join-Path $UserDataDir 'cn_dicts\moegirl.dict.yaml'
        Download-File $mgUrl $mgDest
        Clean-RimeDict -Path $mgDest -DictName 'moegirl' -MaxLen 10
    }

    $zwRel = Invoke-RestMethod -Uri 'https://api.github.com/repos/felixonmars/fcitx5-pinyin-zhwiki/releases/latest' -Headers @{'User-Agent'='Rime-Custom-Setup'}
    $zwUrl = ($zwRel.assets | Where-Object { $_.name -match '^zhwiki-.*\.dict\.yaml$' } | Select-Object -First 1).browser_download_url
    if ($zwUrl) {
        $zwDest = Join-Path $UserDataDir 'cn_dicts\zhwiki.dict.yaml'
        Download-File $zwUrl $zwDest
        Clean-RimeDict -Path $zwDest -DictName 'zhwiki' -MaxLen 8
    }

    # 3. 拉取万象简体中文语法模型 (LTS)
    $gramDest = Join-Path $UserDataDir 'wanxiang-lts-zh-hans.gram'
    if (-not $SkipGrammar) {
        Download-File 'https://github.com/amzxyz/rime-wanxiang-data/releases/download/LTS/wanxiang-lts-zh-hans.gram' $gramDest
    }

    # 4. 关联用户目录并触发小狼毫部署
    New-Item -Path 'HKCU:\Software\Rime\Weasel' -Force | Out-Null
    Set-ItemProperty -Path 'HKCU:\Software\Rime\Weasel' -Name 'RimeUserDir' -Value $UserDataDir -Type String

    if (-not $WeaselDir) {
        $reg = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Rime\Weasel' -ErrorAction SilentlyContinue
        if ($reg -and $reg.WeaselRoot) { $WeaselDir = $reg.WeaselRoot }
    }
    if ($WeaselDir -and (Test-Path (Join-Path $WeaselDir 'WeaselDeployer.exe'))) {
        Write-Host "[Deploy] Triggering WeaselDeployer /deploy..." -ForegroundColor Cyan
        & (Join-Path $WeaselDir 'WeaselServer.exe') /quit
        Start-Sleep -Seconds 1
        & (Join-Path $WeaselDir 'WeaselDeployer.exe') /deploy
        while (Get-Process -Name 'WeaselDeployer' -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 1 }
        cmd.exe /c "start `"`" `"$(Join-Path $WeaselDir 'WeaselServer.exe')`""
        Write-Host "[Done] Deployment complete!" -ForegroundColor Green
    } else {
        Write-Host "[Hint] Weasel not found automatically. Please install Weasel and click 'Deploy'." -ForegroundColor Yellow
    }

    Remove-Item -Recurse -Force $tempDir -ErrorAction SilentlyContinue
} finally {
    $http.Dispose()
}
