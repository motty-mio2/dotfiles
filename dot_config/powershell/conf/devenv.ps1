function wget {
    & (Get-Command -CommandType Application wget) --hsts-file="$Env:XDG_DATA_HOME/wget-hsts" @args
}

function Set-Environment-Value {
    param (
        $ENV_NAME,
        $ENV_VALUE
    )

    $current_setting = [System.Environment]::GetEnvironmentVariable($ENV_NAME, "User")

    # current_setting が設定されていないならば
    if ($null -eq $current_setting) {
        [System.Environment]::SetEnvironmentVariable("$ENV_NAME", "$ENV_VALUE", "User")
    } elseif ($current_setting -ne $ENV_VALUE) {
        # current_setting が設定されている，かつ，設定されている値が $ENV_VALUE でないならば
        # print して，ユーザにどちらを利用するか確認する
        Write-Host "1) Current Setting: $current_setting"
        Write-Host "2) New Setting:     $ENV_VALUE"
        $answer = Read-Host "Which do you want to use? (1/2)"
        if ($answer -eq "2") {
            [System.Environment]::SetEnvironmentVariable("$ENV_NAME", "$ENV_VALUE", "User")
        }
    }
}

function Set-Environment-Path {
    param (
        $ENV_NAME,
        $ENV_VALUE
    )

    $current_setting = [System.Environment]::GetEnvironmentVariable($ENV_NAME, "User")

    if ([string]::IsNullOrEmpty($current_setting)) {
        [System.Environment]::SetEnvironmentVariable("$ENV_NAME", "$ENV_VALUE", "User")
    } elseif (-not $current_setting.Contains($ENV_VALUE)) {
        [System.Environment]::SetEnvironmentVariable("$ENV_NAME", "$ENV_VALUE;$current_setting", "User")
    }
}

function Set-ESP-IDF-Path {
    param (
        $ESP_IDF_PATH = $env:USERPROFILE + "\.espressif"
    )

    Set-Environment-Value -ENV_NAME "IDF_PATH" -ENV_VALUE "$env:USERPROFILE\esp\esp-idf"
    Set-Environment-Value -ENV_NAME "IDF_TOOLS_PATH" -ENV_VALUE "$ESP_IDF_PATH"
}

function Set-XDG-Directory {
    Set-Environment-Value -ENV_NAME "XDG_CONFIG_HOME"    -ENV_VALUE "$env:USERPROFILE\.config"
    Set-Environment-Value -ENV_NAME "XDG_DATA_HOME"      -ENV_VALUE "$env:USERPROFILE\.local\share"
    Set-Environment-Value -ENV_NAME "XDG_CACHE_HOME"     -ENV_VALUE "$env:USERPROFILE\.cache"
    Set-Environment-Value -ENV_NAME "XDG_STATE_HOME"     -ENV_VALUE "$env:USERPROFILE\.local\state"
}

function Disable-Display-Venv {
    Set-Environment-Value -ENV_NAME "VIRTUAL_ENV_DISABLE_PROMPT" -ENV_VALUE "1"
}

function Set-SVLINT-PATH {
    param (
        $SVLINT_CONFIG = $env:USERPROFILE + "\.config\svlint\svlint.toml"
    )

    Set-Environment-Path -ENV_NAME "SVLINT_CONFIG" -ENV_VALUE $SVLINT_CONFIG
}

function Install-Scoop {
    if ( -not (Get-Command "scoop" -ErrorAction SilentlyContinue)) {
        Invoke-WebRequest -useb get.scoop.sh | Invoke-Expression
    }

    $pruneCommandPath = "$HOME\.local\bin\scoop-prune.ps1"
    if (Test-Path $pruneCommandPath) {
        $pruneAlias = scoop alias list | Where-Object { $_.Name -eq "prune" }
        if (-not $pruneAlias) {
            scoop alias add prune "& '$pruneCommandPath' @args" "Prune unmanaged Scoop packages"
        }
    }

    scoop reset *

    $source = if (Test-Path ".chezmoidata") { "-S ." } else { "" }

    # Scoop buckets
    $buckets = (& chezmoi $source execute-template '{{ range $name, $url := .dependencies.scoop.bucket }}{{ $name }}{{ if $url }} {{ $url }}{{ end }}|{{ end }}') -split '\|' | Where-Object { $_ }
    $installedBuckets = scoop bucket list
    foreach ($line in $buckets) {
        $parts = $line -split ' ', 2
        if (-not ($installedBuckets | Select-String -SimpleMatch $parts[0])) {
            if ($parts.Count -eq 2 -and $parts[1]) {
                scoop bucket add $parts[0] $parts[1]
            } else {
                scoop bucket add $parts[0]
            }
        }
    }
}
