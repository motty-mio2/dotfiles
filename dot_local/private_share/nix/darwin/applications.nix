{ pkgs, ... }:
{
  # フォントパッケージをここに追加
  fonts.packages = [
    pkgs.hackgen-font
    pkgs.hackgen-nf-font
  ];

  environment.systemPackages = [
    pkgs.colima
    pkgs.docker
    pkgs.git
    pkgs.git-lfs
    pkgs.tree
  ];

  homebrew = {
    enable = true;
    onActivation.cleanup = "none"; # 既存のBrewアプリを消したくない場合は "none"
    brews = [
      "mas"
    ];
    casks = [
      "azookey"
      "bambu-studio"
      "ghostty"
      "zed"
      "wezterm"
      "raycast"
      "visual-studio-code"
      "autodesk-fusion"
      "kicad"
      "vivaldi"
      "karabiner-elements"
      "google-chrome"
      "firefox"
      "discord"
      "libreoffice"
      "obsidian"
      "slack"
    ];
    masApps = {
      Bitwarden = 1352778147;
      LINE = 539883307;
      RunCatNeo = 6757801838;
    };
  };

  # zshをnix-darwinで管理
  programs.zsh.enable = true;
}
