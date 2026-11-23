{
  config,
  lib,
  ...
}: {
  # === Core XDG files ===
  # Everything here is generated natively by Home Manager. No repo paths are
  # referenced, so the nix/ tree stays self-contained.

  xdg.enable = true;

  # Home Manager owns ~/.config/user-dirs.dirs. The repo's core/shell/user-dirs
  # file is the Arch/dotty equivalent; on NixOS the same paths are declared
  # here so they are generated rather than linked.
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    setSessionVariables = true;

    desktop = "${config.home.homeDirectory}/Desktop";
    documents = "${config.home.homeDirectory}/Documents";
    download = "${config.home.homeDirectory}/Downloads";
    music = "${config.home.homeDirectory}/Media/music";
    pictures = "${config.home.homeDirectory}/Media/images";
    videos = "${config.home.homeDirectory}/Media/videos";
    publicShare = "${config.home.homeDirectory}/Public";
    templates = "${config.home.homeDirectory}/Templates";

    extraConfig = {
      TEMP = "${config.home.homeDirectory}/.local/temp";
      GAMES = "${config.home.homeDirectory}/Media/games";
      BIN = "${config.home.homeDirectory}/.local/bin";
      LIB = "${config.home.homeDirectory}/.local/lib";
      MEDIA = "${config.home.homeDirectory}/Media/server";
    };
  };

  # Keep user binaries in ~/.local/bin, not ~/bin.
  xdg.binHome = "${config.home.homeDirectory}/.local/bin";

  # Use ~/.config and ~/.local/share for third-party apps where possible.
  home.preferXdgDirectories = true;

  xdg.configFile = {
    "ripgrep/config".text = ''
      --smart-case
      --hidden
      --glob '!.git/'
      --glob '!node_modules/'
      --glob '!__pycache__/'
      --glob '!.venv/'
      --glob '!result'
    '';
  };

  home.file.".pythonstartup".text = ''
    import atexit
    import os
    import readline

    readline.parse_and_bind("tab: complete")

    history = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "python", "history")
    os.makedirs(os.path.dirname(history), exist_ok=True)

    try:
        readline.read_history_file(history)
    except FileNotFoundError:
        pass

    def save_history():
        readline.write_history_file(history)

    atexit.register(save_history)
  '';

  # === Dotfiles-specific XDG variables (the rest are managed by HM) ===

  home.sessionVariables = {
    XDG_BIN_DIR = "${config.home.homeDirectory}/.local/bin";
    XDG_DEV_HOME = "${config.home.homeDirectory}/Develop";
    XDG_LIB_HOME = "${config.home.homeDirectory}/.local/lib";
    XDG_MEDIA_HOME = "${config.home.homeDirectory}/Media/server";

    MAIL = "${config.home.homeDirectory}/Documents/mail";
    MAILDIR = "${config.home.homeDirectory}/Documents/mail";
    LEDGER_FILE = "${config.home.homeDirectory}/Documents/ledger/main.journal";
  };

  home.activation.createXdgDirs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    mkdir -p $HOME/.cache
    mkdir -p $HOME/.config
    mkdir -p $HOME/.config/npm
    mkdir -p $HOME/.local/share
    mkdir -p $HOME/.local/state
    mkdir -p $HOME/.local/bin
    mkdir -p $HOME/.local/lib
    mkdir -p $HOME/Develop
    mkdir -p $HOME/.local/temp
    mkdir -p $HOME/Media/games
    mkdir -p $HOME/Media/server
    mkdir -p $HOME/Documents/mail
    mkdir -p $HOME/Documents/ledger
  '';

  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      monospace = [
        "Maple Mono"
        "JetBrainsMono Nerd Font Mono"
        "Noto Sans Mono"
      ];
      sansSerif = ["Noto Sans" "Liberation Sans"];
      serif = ["Noto Serif" "Liberation Serif"];
      emoji = ["Noto Color Emoji"];
    };
  };
}
