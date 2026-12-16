{
  config,
  lib,
  pkgs,
  ...
}:
{
  # === Git: native Home Manager config (stable, not iterated live) ===
  programs.git = {
    enable = true;

    lfs.enable = true;

    settings = {
      user = {
        name = "Chaitanya Dubakula";
        email = "chaitanyarp4@gmail.com";
        signingkey = "~/.ssh/id_ed25519.pub";
      };

      # Enable signing
      gpg.format = "ssh";
      commit.gpgsign = true;

      init.defaultBranch = "master";

      # Convert CRLF to LF when commiting changes back. Useful for when you clone
      # a repo on windows, make changes and try to commit it back without the CRLF
      # line endings showing up as changes.
      core = {
        autocrlf = "input";
        compression = 9;
        preloadindex = true;
        whitespace = "error";
      };

      # GitHub SSH URL.
      url = {
        "git@github.com:Atan-D-RP4/".insteadOf = "gha:";
        "git@github.com:".insteadOf = "gh:";
      };

      status = {
        branch = true;
        showUntrackedFiles = "all";
        showStash = true;
      };

      diff = {
        context = 1;
        renames = true;
        mnemonicPrefix = true;
        colorMoved = "plain";
        algorithm = "histogram";
        wordDiff = "always";
        tool = "nvimdiff";
        # Auto decrypt gpg encrypted files when inspecting diffs.
        "gpg".textconv = "gpg --no-tty --decrypt";
      };

      fetch = {
        # Automatically fetch checked-out submodules when fetching the parent repo.
        recurseSubmodules = "on-demand";
        prune = true;
        pruneTags = true;
        all = true;
      };

      push = {
        # Automatically push checked-out submodules when pushing the parent repo.
        recurseSubmodules = "on-demand";
        autoSetupRemote = true;
        followTags = true;
        default = "simple";

        # Do not set `push.pushOption = "force-with-lease"`: that option is
        # for server-side push options, not git's --force-with-lease. Use the
        # `pushf` alias below when a forced push is actually intended.
      };

      pull = {
        # Prevent merge conflicts when running [[man:git-pull][git pull]], just failing the pull
        # altogether but keeping the newly fetched changes ready for a following merge or rebase.
        # `pull.rebase` is intentionally unset: `pull.ff = "only"` is the
        # effective policy, and setting both makes git abort before rebasing.
        # `default` is not a git setting; it is kept only for parity with the
        # CachyOS config.
        default = "current";
        rebase = true;
        # ff = "only";
      };

      rebase = {
        # Settings for manual rebases; these are not used by `git pull`.
        autostash = true;
        autosquash = true;
        # `interactive` and `autoupdate` are not documented git settings; kept
        # only for parity with the CachyOS config.
        interactive = "preserve";
        autoupdate = true;
        # CachyOS used the deprecated `rebase.merge` spelling; `backend` is
        # the current equivalent.
        backend = "merge";
        rebaseMerges = true;
        missingCommitsCheck = "warn";
        updateRefs = true;
      };

      merge.conflictstyle = "zdiff3";

      rerere = {
        enabled = true;
        autoupdate = true;
      };

      format.coverletter = "auto";
      column.ui = "auto";
      color.ui = "auto";
      branch.sort = "-committerdate";
      tag.sort = "version:refname";
      # Fetch all branches from the remote repository.
      # Commented out right now because setting this globally breaks `git fetch` for some reason.
      # remote.origin.fetch = "+refs/heads/*:refs/remotes/origin/*";

      sendemail = {
        # Mailing lists work through old school E-Mail :sunglasses:.

        # You pull, edit, commit, rebase, merge etc. code just like you would normally but
        # to submit patches upstream you have to email them as a set of patch-series through
        # the [[man:git-send-email][git send-email]] command. This will send an initial message for the first patch
        # (or a cover-letter) and then send the remaining messages as replies to that initial
        # message. Developers on the mailing list will respond to each patch individually and
        # when ready rebase the patch series onto the repository.

        # When creating a follow up set of patches you should export the patch-set with the
        # reroll-count argument to increment the patch:
        #   git format-patch --reroll-count=2 HEAD -- outputfile.patch
        # You should then find the email chain tracking your pull request and select the raw
        # Message-ID field and supply this as the --in-reply-to argument to git-send-email to
        # continue the message chain. For example:
        #   git send-email --to 62994@debbugs.gnu.org -v2 --in-reply-to='<handler.62994.B.168208734930664.ack@debbugs.gnu.org>' *.patch

        # See also [[https://git-send-email.io][git-send-email.io]].

        # Don't force reviewing and annotating each patch before sending.
        annotate = false;

        # smtpuser = USERNAME@gmail.com
        # from = USERNAME@gmail.com
        # smtpserver = smtp.gmail.com
        # smtpencryption = tls
        # smtpserverport = 587
        # SMTP server configuration for GMail.
      };

      # credential."mail.kisara.moe".helper = "store";
      credential."smtp.gmail.com".helper = "store";

      alias = {
        c = "commit";
        s = "status -s";
        a = "add";
        b = "branch";
        # The CachyOS config repeated `b` for blame, so the later value won and
        # `git b` actually ran blame. Keep branch as `b` and expose blame here.
        bl = "blame -w -M -C -C -C";
        # cl = "!dot-git-clone";
        d = "diff";
        l = "log --oneline --pretty=format:'%C(bold blue)%h%Creset %C(bold green)(%ar)%Creset %C(bold red)%d%Creset %s %C(dim white)<%an>%Creset' --abbrev-commit";
        ch = "checkout";
        pushf = "push --force-with-lease";
        rcls = "config --list";
        unstage = "reset HEAD --";
        undo = "reset HEAD~";
        # z = "!git-fzlog";
        permission-reset = "!git diff -p -R | grep -E \"^(diff|(old|new) mode)\" | git apply";
      };

      # Optional per-user identity/remote snippets; Git ignores absent files.
      # None are read from the dotfiles checkout by this flake.
      include.path = [
        "config.d/github"
        "config.d/gitlab"
        "config.d/local"
      ];
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  # Delta is wired into git by Home Manager (core.pager + interactive diff
  # filter); do not also set git's own delta settings.
  # programs.delta = {
  #   enable = true;
  #   enableGitIntegration = true;
  #   options = {
  #     line-numbers = true;
  #     side-by-side = true;
  #     navigate = true;
  #     syntax-theme = "Catppuccin Mocha";
  #   };
  # };

  # === Development packages ===
  home.packages = with pkgs; [
    sqlite
    glow
    # httpie
  ];

  home.sessionVariables = {
    GOPATH = "${config.xdg.dataHome}/go";
    GOBIN = "${config.xdg.dataHome}/go/bin";
    GOMODCACHE = "${config.xdg.dataHome}/go/pkg/mod";
    GOCACHE = "${config.xdg.cacheHome}/go-build";
    GOENV = "${config.xdg.configHome}/go/env";

    CARGO_HOME = "${config.xdg.dataHome}/cargo";
    RUSTUP_HOME = "${config.xdg.dataHome}/rustup";

    DENO_DIR = "${config.xdg.cacheHome}/deno";
    DENO_INSTALL_ROOT = "${config.xdg.dataHome}/deno";

    MISE_DATA_DIR = "${config.xdg.dataHome}/mise";
    GRADLE_USER_HOME = "${config.xdg.dataHome}/gradle";

    NODE_REPL_HISTORY = "${config.xdg.stateHome}/node_repl_history";
    NPM_CONFIG_USERCONFIG = "${config.xdg.configHome}/npm/npmrc";
    NPM_CONFIG_CACHE = "${config.xdg.cacheHome}/npm";
    NPM_CONFIG_LOGS_DIR = "${config.xdg.stateHome}/npm/logs";
    NPM_CONFIG_LOGS_MAX = 0;
    NPM_CONFIG_PREFIX = "${config.xdg.dataHome}/npm";

    STACK_XDG = "1";
    PYTHONSTARTUP = "$HOME/.pythonstartup";
    PYTHONPYCACHEPREFIX = "${config.xdg.cacheHome}/python/pycache";
    UV_CACHE_DIR = "${config.xdg.cacheHome}/uv";
    UV_PYTHON_INSTALL_DIR = "${config.xdg.dataHome}/uv/python";
    UV_TOOL_DIR = "${config.xdg.dataHome}/uv/tools";
    UV_TOOL_BIN_DIR = "${config.xdg.dataHome}/uv/bin";
  };

  # Keep language toolchain shims ahead of ~/.local/bin, as in the former
  # explicit import order; auto-discovery sorts module filenames.
  home.sessionPath = lib.mkBefore [
    "${config.xdg.dataHome}/cargo/bin"
    "${config.xdg.dataHome}/deno/bin"
  ];
}
