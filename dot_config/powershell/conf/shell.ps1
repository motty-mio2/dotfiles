#function which {
#gcm $args | fl
#   Get-Command $args | Format-List
#}

function open ($target = (Get-Location).Path) {
    Start-Process $target
}

function touch {
    New-Item -type file $args
}

function single2double($Target_Path) {
    $str = Convert-Path $Target_Path
    $out = ""
    for ($i = 0; $i -lt $str.Length - 1; $i++) {
        $out = $out + $str[$i]
        if ( $str[$i] -eq "\" -and $str[$i + 1] -ne "\") {
            $out = $out + "\"
        }
    }

    $out = $out + $str[-1]
    Write-Output $out
}

function wslp ($Target_Path) {
    $out = single2double($Target_Path)

    wsl wslpath -u $out
}

function Directory_Break_Single {
    $Child_Path = Convert-Path $args
    $Parent_Path = Split-Path $Child_Path -parent
    if (Test-Path $Child_Path -PathType Container) {
        $Parent_Path = Split-Path $Child_Path -parent
        Move-Item $Child_Path/* $Parent_Path
        Remove-Item -Recurse $Child_Path
    }
}

function Directory_Break {
    $Child_Path = Convert-Path $args

    if ($Child_Path.GetType().FullName -eq "System.String") {
        Directory_Break_Single $Child_Path
    } else {
        foreach ($item in $Child_Path) {
            Directory_Break_Single $item
        }
    }
}
Set-Alias db Directory_Break

function mkcd {
    Param ($dir)

    if (-Not (Test-Path -Type Container $dir) ) {
        New-Item -ItemType Directory $dir
    }
    Set-Location $dir
}

function ln([switch] $s, [string] $filePath, [string] $symlink) {
    if ($s) {
        New-Item -ItemType SymbolicLink -Value $filePath -Path $symlink | Out-Null
    } else {
        New-Item -ItemType HardLink -Value $filePath -Path $symlink | Out-Null
    }
}

try {
    Remove-Alias ls -ErrorAction Stop
} catch {
}

function ls {
    Get-ChildItem $Args | Where-Object { $_.Name -notmatch '^\.' }
}

function lh {
    Get-ChildItem $Args | Where-Object { $_.Name -match '^\.' }
}

Set-Alias ll Get-ChildItem

function paste {
    Get-Clipboard
}

function bwx {
    if (-not (Get-Command bw -ErrorAction SilentlyContinue)) {
        Write-Error "bw not found"
        return
    }

    $statusArgs = @('status')
    if ($env:BW_SESSION) {
        $statusArgs += @('--session', $env:BW_SESSION)
    }

    $status = $null
    try {
        $status = & bw @statusArgs 2>$null | ConvertFrom-Json
    } catch {
        #
    }

    if ($LASTEXITCODE -eq 0 -and $status -and $status.status -eq "unlocked") {
        return
    }

    if ($status -and $status.status -eq "unauthenticated") {
        $session = bw login --raw
    } else {
        $session = bw unlock --raw
    }

    if ($LASTEXITCODE -ne 0 -or -not $session) {
        Write-Error "bw auth failed"
        return
    }
    $env:BW_SESSION = "$session".Trim()
}

function gime {
    Param (
        [ValidateSet ("property", "dictionary", "register", "write", "palette" )]$option)

    switch ($option) {
        "property" { $argument = " --mode=config_dialog" }
        "dictionary" { $argument = " --mode=dictionary_tool" }
        "register" { $argument = " --mode=word_register_dialog" }
        "write" { $argument = " --mode=hand_writing" }
        "palette" { $argument = " --mode=character_palette" }
        Default { $argument = $null }
    }
    cmd /C (Start-Process "C:\Program Files (x86)\Google\Google Japanese Input\GoogleIMEJaTool.exe"${argument})
}

function msime {
    Param (
        [ValidateSet ("ADDSYSDICT", "CHECKSYSDICT", "REMOVESYSDICT"
            , "SETKANAINPUT", "GETKANAINPUT" , "SETCUSTOMDICTPATH"
            , "GETCUSTOMDICTPATH", "FIXCUSTOMDICT", "CODEAREAFORCONVERT"
            , "SETOKURIGANAOPTION", "GETOKURIGANAOPTION", "SETKEYTEMPLATE"
            , "SETKUTOUTEN", "RESET", "LOADAUTOTUNEDATA"
            , "SAVEAUTOTUNEDATA", "REMOVEAUTOTUNEDATA", "SETFILTERDICT"
            , "GETFILTERDICT", "REMOVEFILTERDICT", "HELP"
        )]$argument)

    C:\Windows\System32\IME\IMEJP\imjpuexc.exe ${argument}
}

function Set-Better-Windows {
    # HKCU 設定は ~/.config/windows/registry.dsc.yaml (Apply-Windows-Registry) に移行済み。
    # ここには管理者権限 (HKLM) が必要な項目のみ残す。
    # エクスプローラ周り重い人向け覚書
    # https://forest.watch.impress.co.jp/docs/serial/yajiuma/1523696.html
    # ハードウェアクロックをUTCに変更
    sudo reg add "HKEY_LOCAL_MACHINE\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /d 1 /t REG_DWORD /f
    # C:\Program Files\Windows Defender\MsMpEng.exe を除外パスに追加
    sudo reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows Defender\Exclusions\Paths" /v "C:\Program Files\Windows Defender\MsMpEng.exe" /t REG_DWORD /d "0" /f
    # MsMpEng.exe を除外プロセスに追加
    sudo reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows Defender\Exclusions\Processes" /v "MsMpEng.exe" /t REG_DWORD /d "0" /f
    # C:\Program Files\Windows Defender\MsMpEng.exe の除外パス設定をクエリ
    sudo reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows Defender\Exclusions\Paths" /v "C:\Program Files\Windows Defender\MsMpEng.exe"
    # MsMpEng.exe の除外プロセス設定をクエリ
    sudo reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows Defender\Exclusions\Processes" /v "MsMpEng.exe"
    # 24H2 sudo をインライン (normal) モードで有効化、gsudo がないとできないという矛盾はいったん置いておく
    sudo reg add "HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Sudo" /v "Enabled" /t REG_DWORD /d "3" /f
}

function Reset-Broken-Windows {
    # https://togetter.com/li/2473163

    sudo sfc /scannow
    sudo DISM /Online /Cleanup-Image /CheckHealth
    sudo DISM /Online /Cleanup-Image /ScanHealth
    sudo DISM /Online /Cleanup-Image /RestoreHealth
}
