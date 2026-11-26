{
  lib,
  pkgs,
  ...
}: {
  # Kitty is declared natively: Home Manager owns kitty.conf, so there is no
  # overlap with the readline/inputrc ownership in shell.nix.

  programs.kitty = {
    enable = true;

    # Maple Mono is already installed system-wide through NixOS.
    font = {
      name = "Maple Mono";
      size = 10.0;
    };

    settings = {
      # Terminal features
      copy_on_select = true;
      strip_trailing_spaces = "smart";
      clipboard_control = "write-clipboard write-primary read-clipboard read-primary";

      shell = "${pkgs.fish}/bin/fish";

      cursor_shape = "block";
      cursor_trail = 4;

      force_ltr = false;
      open_url_with = "xdg-open";
      url_prefixes = "http https file ftp";

      enable_audio_bell = false;

      # Scrollback
      scrollback_pager = ''
        nvim -c "set signcolumn=no showtabline=0" +"nnoremap q ZQ" -c "silent write! /tmp/kitty_scrollback_buffer | te cat /tmp/kitty_scrollback_buffer - "
      '';

      # Font variants
      bold_font = "auto";
      italic_font = "auto";
      bold_italic_font = "auto";

      # Appearance
      background_opacity = 0.8;
      dynamic_background_opacity = true;

      window_border_width = "0pt";
      window_padding_width = 0;

      confirm_os_window_close = 0;
      allow_remote_control = true;

      # Tab bar
      tab_bar_edge = "bottom";
      tab_bar_style = "powerline";
      tab_powerline_style = "slanted";

      tab_title_template = "{title}{' :{}:'.format(num_windows) if num_windows > 1 else ''}";
    };

    keybindings = {
      "ctrl+shift+u" = "scroll_page_up";
      "ctrl+shift+d" = "scroll_page_down";

      "ctrl+shift+k" = "scroll_line_up";
      "ctrl+shift+j" = "scroll_line_down";

      "ctrl+shift+a" = "scroll_home";
      "ctrl+shift+e" = "scroll_end";

      "ctrl+shift+z" = "scroll_to_prompt -1";

      "ctrl+shift+t" = "new_tab_with_cwd";
      "ctrl+shift+f" = "show_scrollback";
    };

    environment = {
      KITTY = "true";
      TERMINAL = "kitty";
    };

    # Home Manager manages Fish integration rather than relying on
    # Kitty to inject shell startup code.
    shellIntegration = {
      mode = "no-rc";
      enableFishIntegration = true;
    };

    # DMS dynamically generates these files using Matugen.
    # Insert them before the settings generated above so that
    # explicit Home Manager settings take precedence.
    extraConfig = lib.mkBefore ''
      include dank-tabs.conf
      include dank-theme.conf
    '';
  };
}
