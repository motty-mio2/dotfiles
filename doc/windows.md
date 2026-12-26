# Windows セットアップ・管理ガイド

Windows 環境でのパッケージ導入・環境変数・レジストリ設定に使う PowerShell 関数と設定ファイルの一覧です。

## WinGet DSC（`winget configure`）

まず chezmoi でテンプレートを適用してから各関数を実行します。

```powershell
chezmoi apply -k -x externals
```

| 関数 | 対象ファイル | 生成元 | 内容 |
| --- | --- | --- | --- |
| `Apply-Windows-Packages` | `~/.config/windows/packages.dsc.yaml` | `.chezmoidata/dependencies/common.toml` (`[dependencies.desktop]`) + 基本ツール | GUI アプリ・基本システムツールの一括導入 |
| `Apply-Windows-Environment` | `~/.config/windows/environment.dsc.yaml` | `.chezmoidata/environment_variables.toml` | ユーザー環境変数（`HKCU\Environment`）の設定。GUI アプリにも反映される（`PATH` は対象外） |
| `Apply-Windows-Registry` | `~/.config/windows/registry.dsc.yaml` | `dot_config/windows/registry.dsc.yaml.tmpl` | スタートメニュー・タスクバー・エクスプローラー等の `HKCU` レジストリ設定 |

> [!NOTE]
> `Apply-Windows-Environment` / `Apply-Windows-Registry` の反映後、起動中のアプリやエクスプローラーには再起動またはサインインし直しが必要な場合があります。

> [!NOTE]
> WinGet DSC の `Microsoft.WinGet.DSC/WinGetPackage` は `--override` をサポートしていないため、カスタムインストールオプションが必要なツールは個別関数で管理しています。

## 個別インストーラー（`--override` 付き）

| 関数 | パッケージ ID | 備考 |
| --- | --- | --- |
| `Install-OpenSSH` | `Microsoft.OpenSSH.Preview` | `--override ADDLOCAL=Client` |
| `Install-VSCode` | `Microsoft.VisualStudioCode` | `/VERYSILENT /NORESTART /MERGETASKS="!runcode,addcontextmenufiles,addcontextmenufolders,associatewithfiles,addtopath"` |

## 管理者権限（`HKLM`）が必要な設定

| 関数 | 内容 |
| --- | --- |
| `Set-Better-Windows` | UTC ハードウェアクロック、Defender 除外、Windows 24H2 ネイティブ sudo 有効化など `sudo` が必要な `HKLM` 設定のみ |
| `Reset-Broken-Windows` | `sfc /scannow` と `DISM` 修復 |

## PowerShell モジュール

| 関数 | 内容 |
| --- | --- |
| `Install-PowerShell-Modules` | `.chezmoidata/dependencies/common.toml` の `powershell` リストを `Install-Module -Scope CurrentUser -Force` で導入 |

## Scoop

| 関数 | 内容 |
| --- | --- |
| `Install-Scoop` | Scoop 本体と `.chezmoidata/dependencies/scoop.toml` の bucket 追加 |
| `Install-Scoop-Tools` | `~/.config/scoop/cli.json` を import |
| `Install-Scoop-Dev-Tools` | `~/.config/scoop/dev.json` を import |
| `Install-Scoop-GUI-Tools` | `~/.config/scoop/gui.json` を import |
| `supdate` | Scoop 本体・パッケージ更新とクリーンアップ |
| `sprune` | 管理外パッケージの整理 |

定義元は `dot_config/powershell/conf/packages.ps1` / `devenv.ps1` / `shell.ps1` です。
