{
  config,
  lib,
  pkgs,
  ...
}:
let
  # A list, rather than an attribute set, preserves the two intentional
  # bindings for alt-j and alt-k (input history vs. accepting a selection).
  fzfBindings = [
    {
      key = "ctrl-j";
      action = "down";
    }
    {
      key = "ctrl-k";
      action = "up";
    }
    {
      key = "ctrl-u";
      action = "page-up";
    }
    {
      key = "ctrl-d";
      action = "page-down";
    }

    {
      key = "alt-u";
      action = "preview-page-up";
    }
    {
      key = "alt-d";
      action = "preview-page-down";
    }
    {
      key = "ctrl-n";
      action = "preview-down";
    }
    {
      key = "ctrl-p";
      action = "preview-up";
    }
    {
      key = "ctrl-i";
      action = "toggle-preview";
    }
    {
      key = "alt-i";
      action = "toggle-preview";
    }

    {
      key = "shift-left";
      action = "backward-word";
    }
    {
      key = "shift-right";
      action = "forward-word";
    }
    {
      key = "ctrl-b";
      action = "backward-word";
    }
    {
      key = "ctrl-f";
      action = "forward-word";
    }
    {
      key = "ctrl-h";
      action = "backward-char";
    }
    {
      key = "ctrl-l";
      action = "forward-char";
    }

    {
      key = "alt-return";
      action = "print-query";
    }
    {
      key = "alt-bspace";
      action = "clear-query";
    }

    {
      key = "alt-j";
      action = "accept";
    }
    {
      key = "alt-k";
      action = "accept-non-empty";
    }
    {
      key = "alt-q";
      action = "jump";
    }
    {
      key = "ctrl-q";
      action = "jump-accept";
    }

    {
      key = "alt-a";
      action = "select-all";
    }
    {
      key = "alt-x";
      action = "deselect-all";
    }

    {
      key = "ctrl-y";
      action = "execute-silent(echo {} | clip)";
    }

    {
      key = "ctrl-s";
      action = "toggle-search";
    }
    {
      key = "ctrl-space";
      action = "toggle+down";
    }
    {
      key = "ctrl-o";
      action = "top";
    }

    {
      key = "alt-j";
      action = "next-history";
    }
    {
      key = "alt-k";
      action = "previous-history";
    }
  ];

  fzfColors = {
    fg = "-1";
    bg = "-1";
    "fg+" = "-1";
    "bg+" = "-1";
    hl = "#df5273";
    "hl+" = "#e93c58";
    info = "#af87ff";
    prompt = "#5fff87";
    pointer = "#ff87d7";
    marker = "#ff87d7";
    spinner = "#ff87d7";
  };

  renderBinding = binding: "--bind " + lib.escapeShellArg (binding.key + ":" + binding.action);
in
{
  # === Readline: declared natively so Home Manager owns ~/.inputrc ===
  programs.readline = {
    enable = true;
    includeSystemConfig = false;

    variables = {
      editing-mode = "emacs";

      input-meta = true;
      output-meta = true;
      convert-meta = true;
      bell-style = "none";
      page-completions = false;

      colored-stats = true;
      colored-completion-prefix = true;
      menu-complete-display-prefix = true;

      bind-tty-special-chars = false;
    };

    # Conditional directives go here.
    extraConfig = ''
      $if mode=vi
      set show-mode-in-prompt on
      set vi-cmd-mode-string "\1\e[2 q\2"
      set vi-ins-mode-string "\1\e[6 q\2"
      $endif

      $if term=dumb
      $else
      $if mode=emacs
      # Conflicts with GDB :/.
      # "\C-h": backward-word
      # "\C-l": forward-word
      # "\C-j": next-history
      # "\C-k": previous-history

      "\M-j": history-search-forward
      "\M-k": history-search-backward

      "\C-u": universal-argument

      "\M-d": kill-line
      "\C-d": backward-kill-line
      "\M-w": unix-filename-rubout

      # "\M-s": character-search
      # "\M-r": character-search-backward

      "\M-e": edit-and-execute-command

      # move words, skip seperators (eg. /)
      "\M-h": vi-bWord
      "\M-l": vi-fWord
      ## Meta-left and Meta-right
      "\e[1;3D": vi-bWord
      "\e[1;3C": vi-fWord

      # Macros
      "\M-xl": "| less"
      "\M-xh": "| head -n "
      "\M-xc": "| clip"
      "\M-x`": "\C-e`\C-a`"
      "\M-xe": "emacsclient -nw"

      # Compatibility
      ## allow the use of the Home/End keys
      "\e[1~": beginning-of-line
      "\e[4~": end-of-line

       ## allow the use of the Delete/Insert keys
      "\e[3~": delete-char
      "\e[2~": quoted-insert

      ## mappings for Ctrl-left-arrow and Ctrl-right-arrow for word moving
      "\e[1;5C": forward-word
      "\e[1;5D": backward-word
      "\e[5C": forward-word
      "\e[5D": backward-word
      "\e\e[C": forward-word
      "\e\e[D": backward-word

      $if term=rxvt
      "\e[7~": beginning-of-line
      "\e[8~": end-of-line
      "\eOc": forward-word
      "\eOd": backward-word
      $endif # term=rxvt

      $endif # mode=emacs

      $endif # term!=dumb
    '';
  };

  # Keep Bash as the POSIX login shell for remote commands, but hand
  # interactive SSH TTY sessions to the configured Home Manager Fish shell.
  programs.bash = {
    enable = true;
    initExtra = ''
      if [[ -n "''${SSH_TTY:-}" && -t 0 && -t 1 && -z "''${HM_SSH_FISH_STARTED:-}" ]]; then
	export HM_SSH_FISH_STARTED=1
	exec "${pkgs.fish}/bin/fish"
      fi
    '';
  };

  # === Fish shell configuration ===
  programs.fish = {
    enable = true;

    shellAliases = {
      ls = "ls -latr --hyperlink=auto --color=auto";
      rm = "rm -v";
      mv = "mv -iv";
      cp = "cp -iv";
      ln = "ln -iv";
      dd = "dd status=progress";
      mkdir = "mkdir -v -p";
      chmod = "chmod -v";
      grep = "grep  --color=auto";
      fgrep = "fgrep --color=auto";
      egrep = "egrep --color=auto";
      qa = "pushd";
      qd = "popd";
      qq = "dirs -v";
      q1 = "pushd +1";
      q2 = "pushd +2";
      q3 = "pushd +3";
      q4 = "pushd +4";
      q5 = "pushd +5";
      q6 = "pushd +6";
      q7 = "pushd +7";
      q8 = "pushd +8";
      q9 = "pushd +9";
    };

    shellAbbrs = {
      mkdir = "mkdir -p";
      cdv = "cd $XDG_DEV_HOME/repos/";
      cdc = "cd $XDG_CONFIG_HOME/";
    };

    functions = {
      wttr = ''
        if test (count $argv) -eq 0
          curl wttr.in
        else
          curl wttr.in/$argv
        end
      '';

      bw = ''
        if type -q deno
          deno run -A npm:@bitwarden/cli $argv
        end
      '';

      kubectl = ''
        if type -q k3s
          k3s kubectl --kubeconfig=$XDG_CONFIG_HOME/.kube/config $argv
        end
      '';

      ytplay = ''
        if type -q mpv; and type -q uv; and type -q deno
          read -P "Song Name: " song
          test -z "$song"; and return
          mpv \
            --no-video \
            --ytdl=yes \
            --script-opts=ytdl_hook-ytdl_path="$HOME/.local/bin/yt-dlp" \
            "ytdl://ytsearch1:$song"
        end
      '';
    };

    interactiveShellInit = ''
      set -g fish_greeting
      set -g fish_command_timeout 2000
      fish_vi_key_bindings

      if type -q fastfetch; and not set -q NVIM
        fastfetch
      end

      if type -q kitty;
        alias ssh="kitten ssh"
      end

      if type -q nvim
        bind -M insert ctrl-e 'nvim' repaint
        bind -M default ctrl-e 'nvim' repaint
        bind -M insert ctrl-o 'nvim +Oil' repaint
        bind -M default ctrl-o 'nvim +Oil' repaint
      end
    '';
  };

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
    colors = fzfColors;

    historyWidget.command = "";
    defaultOptions = map renderBinding fzfBindings ++ [
      ("--history " + lib.escapeShellArg "${config.xdg.stateHome}/fzf/history/default")
      "--history-size 1000000"
      "--color dark"
      "--no-separator"
      "--preview-label-pos=3"
      "--preview-window=right,50%"
      "--cycle"
    ];
  };

  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;
  };

  programs.atuin = {
    enable = true;
    enableFishIntegration = true;

    settings = {
      auto_sync = true;
      sync_frequency = "5m";
      update_check = false;
      search_mode = "fuzzy";
      daemon = {
        enabled = true;
        autostart = true;
      };
      ai.enabled = true;
      threads.capture = true;
      filter_mode_shell_up_key_binding = "directory";
      style = "compact";
      inline_height = 20;
      show_preview = true;
      enter_accept = true;
    };
  };

  home.packages = with pkgs; [
    bat
  ];

  home.sessionVariables = {
    PAGER = "bat -p";
    LESS = "-R -S -i --save-marks -x4";
    MAN_KEEP_FORMATTING = "1";
    MANROFFOPT = "-P -c";
    MANPAGER = "nvim +Man!";

    BROWSER = "zen-beta";
    OPENER = "xdg-open";
    SHELL = "${pkgs.fish}/bin/fish";
    ESHELL = "${pkgs.fish}/bin/fish";
    SH_BANNER = "0";

    PYTHONIOENCODING = "utf-8";

    MISE_ENABLE_TOOLS = "python,go,rust,node,zig";

    # Telemetry preferences
    DO_NOT_TRACK = "1";
    GH_TELEMETRY = "false";
    HOMEBREW_NO_ANALYTICS = "1";
    SAM_CLI_TELEMETRY = "0";
    AZURE_CORE_COLLECT_TELEMETRY = "0";
    STRIPE_CLI_TELEMETRY_OPTOUT = "1";
    GATSBY_TELEMETRY_DISABLED = "1";
    HASURA_GRAPHQL_ENABLE_TELEMETRY = "false";
    DOTNET_CLI_TELEMETRY_OPTOUT = "true";
    NEXT_TELEMETRY_DISABLED = "1";
    AUTOMATEDLAB_TELEMETRY_OPTOUT = "1";

    CLAUDE_CODE_ENABLE_TELEMETRY = "0";
    DISABLE_TELEMETRY = "1";
    DISABLE_AUTOUPDATER = "1";
    DISABLE_ERROR_REPORTING = "1";
    DISABLE_BUG_COMMAND = "1";

    PARALLEL_HOME = "${config.xdg.dataHome}/parallel";
  };

  home.sessionPath = [ "$HOME/.local/bin" ];
}
