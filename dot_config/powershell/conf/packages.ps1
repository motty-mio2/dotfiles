function mupdate {
    mise self-update --quiet
    mise upgrade --bump
    mise cache prune
}

function supdate {
    scoop update
    scoop update *
    scoop cleanup *
}

function wupdate {
    winget upgrade $args
}


function Install-rust-Tools {
    $components = (chezmoi execute-template '{{.dependencies.rustup | join " " }}') -split '\s+' | Where-Object { $_ }
    if ($components.Count -gt 0) {
        rustup component add $components
    }
}

function Install-uv-Tools {
    param (
        $UV_ENV = "$env:USERPROFILE\.local\bin",
        $executableName = "uv.exe"
    )

    $tools = (chezmoi execute-template '{{- .dependencies.pip | join " " -}}') -split '\s+' | Where-Object { $_ }
    foreach ($tool in $tools) {
        & "$UV_ENV\$executableName" tool install --upgrade $tool
    }

    & "$UV_ENV\$executableName" tool install --upgrade --from git+https://github.com/motty-mio2/dixp dixp
}

function Install-gh-extension {
    $extensions = (chezmoi execute-template '{{- if hasKey .dependencies "gh_extension" }}{{ .dependencies.gh_extension | join " " }}{{ end -}}') -split '\s+' | Where-Object { $_ }
    foreach ($ext in $extensions) {
        gh extension install $ext --force
    }
}

function Install-PowerShell-Modules {
    $modules = (chezmoi execute-template '{{- if hasKey .dependencies "powershell" }}{{ .dependencies.powershell | join " " }}{{ end -}}') -split '\s+' | Where-Object { $_ }
    foreach ($mod in $modules) {
        if (-not (Get-Module -ListAvailable -Name $mod)) {
            Install-Module -Name $mod -Scope CurrentUser -Force
        }
    }
}

function Install-Scoop-Tools {
    $file = Join-Path $Env:USERPROFILE ".config\scoop\cli.json"
    if (Test-Path $file) {
        scoop import $file
    } else {
        Write-Warning "Scoop CLI configuration not found: $file. Run chezmoi apply first."
    }
}

function Install-Scoop-Dev-Tools {
    $file = Join-Path $Env:USERPROFILE ".config\scoop\dev.json"
    if (Test-Path $file) {
        scoop import $file
    } else {
        Write-Warning "Scoop dev configuration not found: $file. Run chezmoi apply first."
    }
}

function Install-Scoop-GUI-Tools {
    $file = Join-Path $Env:USERPROFILE ".config\scoop\gui.json"
    if (Test-Path $file) {
        scoop import $file
    } else {
        Write-Warning "Scoop GUI configuration not found: $file. Run chezmoi apply first."
    }
}

function sprune {
    scoop prune @args
}

function Apply-Windows-Packages {
    $file = Join-Path $Env:USERPROFILE ".config\windows\packages.dsc.yaml"
    if (Test-Path $file) {
        winget configure -f $file --accept-configuration-agreements
    } else {
        Write-Warning "WinGet packages configuration file not found: $file. Run chezmoi apply first."
    }
}

function Apply-Windows-Environment {
    $file = Join-Path $Env:USERPROFILE ".config\windows\environment.dsc.yaml"
    if (Test-Path $file) {
        winget configure -f $file --accept-configuration-agreements
    } else {
        Write-Warning "WinGet environment configuration file not found: $file. Run chezmoi apply first."
    }
}

function Apply-Windows-Registry {
    $file = Join-Path $Env:USERPROFILE ".config\windows\registry.dsc.yaml"
    if (Test-Path $file) {
        winget configure -f $file --accept-configuration-agreements
    } else {
        Write-Warning "WinGet registry configuration file not found: $file. Run chezmoi apply first."
    }
}

function Install-OpenSSH {
    winget install --id Microsoft.OpenSSH.Preview --source winget --accept-package-agreements --accept-source-agreements --override ADDLOCAL=Client
}

function Install-VSCode {
    winget install --id Microsoft.VisualStudioCode --source winget --accept-package-agreements --accept-source-agreements --override "/VERYSILENT /NORESTART /MERGETASKS=!runcode,addcontextmenufiles,addcontextmenufolders,associatewithfiles,addtopath"
}

