{
  description = "Atan's NixOS + Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    nyxpkgs = {
      url = "github:chaotic-cx/nyx";
      inputs.home-manager.follows = "home-manager";
    };
    # Nyx's nixpkgs is not followed or pinned here: `nyxUnstablePkgsFor`
    # below derives it from the nixpkgs node in this input's own
    # flake.lock, so Nyx and its nixpkgs move together on update.
    nyxpkgs-unstable = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };

    nurpkgs = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    git-hooks-nix = {
      url = "github:cachix/git-hooks.nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };
    };

    nix-index = {
      url = "github:nix-community/nix-index";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-unstable = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    cachyos-settings = {
      url = "github:Daaboulex/cachyos-settings-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      zen-browser,
      nix-cachyos-kernel,
      lanzaboote,
      ...
    }@inputs:
    let
      hosts = {
        nixos-x550jx = {
          system = "x86_64-linux";
          users = [ "atan" ];
        };
      };
      userProfiles = {
        atan.desktopProfiles = [ "niri-dms" ];
      };
      desktopProfiles = {
        niri-dms = {
          systemModules = [ ./modules/system/niri-session.nix ];
          homeModules = [ ./modules/home/niri-dms.nix ];
        };
      };
      defaultHost = "nixos-x550jx";
      defaultUser = builtins.head hosts.${defaultHost}.users;

      # Nyx package set on the nixpkgs revision recorded in Nyx's own
      # flake.lock — the revision its CI builds `niri_git` against, so the
      # derivation substitutes from nyx-cache.chaotic.cx. Reading the lock
      # directly (instead of a separate pin input) makes the pairing
      # atomic: updating `nyxpkgs-unstable` always brings its nixpkgs.
      nyxUnstablePkgsFor =
        system:
        let
          nyxLock = builtins.fromJSON (builtins.readFile (inputs.nyxpkgs-unstable.outPath + "/flake.lock"));
          src = builtins.fetchTree nyxLock.nodes.nixpkgs.locked;
        in
        import src {
          inherit system;
          overlays = [ inputs.nyxpkgs-unstable.overlays.default ];
        };

      systems = nixpkgs.lib.unique (map (host: host.system) (builtins.attrValues hosts));
      forEachSystem = nixpkgs.lib.genAttrs systems;
      importNixFiles = import ./lib/import-nix-files.nix { lib = nixpkgs.lib; };
      profilesForUser = username: userProfiles.${username}.desktopProfiles or [ ];
      profilesForHost = host: nixpkgs.lib.unique (nixpkgs.lib.concatMap profilesForUser host.users);

      # Package sets from the other repositories, exposed as module arguments
      # alongside `pkgs` (e.g. `nyxpkgs.niri`). Cached repos keep their own
      # pinned nixpkgs so derivations match their binary caches (see the
      # substituters/trusted-public-keys in configuration.nix); NUR publishes
      # no cache, so `nurpkgs` rides the root nixpkgs.
      repoPkgsFor =
        system:
        let
          inherit (inputs)
            nixpkgs-unstable
            nyxpkgs
            nyxpkgs-unstable
            nurpkgs
            neovim-nightly-overlay
            ;
        in
        {
          pkgs-unstable = nixpkgs-unstable.legacyPackages.${system};
          nyxpkgs = nyxpkgs.legacyPackages.${system};
          nyxpkgs-unstable = nyxUnstablePkgsFor system;
          nurpkgs = nixpkgs.legacyPackages.${system}.extend nurpkgs.overlays.default;
          # Upstream's own guidance when the overlay's expected package set
          # differs (26.11 ships libghostty-vt 0.1.0; nightly needs 1.0.2):
          # use the flake's package output instead of overlaying it. This is
          # the CI-built unwrapped nightly (nix-community.cachix.org), used
          # directly by system packages and wrapped by programs.neovim.
          neovim_nightly = neovim-nightly-overlay.packages.${system}.default;
        };

      mkHomeModules =
        hostName: username:
        let
          localHomeModule = "/home/${username}/.config/nix/home.nix";
          impureEvaluation = builtins.getEnv "HOME" != "";
        in
        [ ./home.nix ]
        ++ importNixFiles ./users/${username}/home
        ++ importNixFiles ./hosts/${hostName}/home
        ++ importNixFiles ./hosts/${hostName}/users/${username}/home
        ++ nixpkgs.lib.concatMap (profile: desktopProfiles.${profile}.homeModules) (
          profilesForUser username
        )
        ++ nixpkgs.lib.optional (impureEvaluation && builtins.pathExists localHomeModule) localHomeModule;

      cachyosSettingsModule = inputs.cachyos-settings + "/module.nix";

      # Standalone Home Manager output for build/evaluation experiments.
      # On this NixOS host, the embedded module below owns activation; do not
      # run `home-manager switch` against this output on the same account.
      mkHome =
        hostName: username:
        home-manager.lib.homeManagerConfiguration {
          pkgs = self.nixosConfigurations.${hostName}.pkgs;
          extraSpecialArgs = {
            inherit inputs username;
          }
          // repoPkgsFor hosts.${hostName}.system;
          modules = [
            zen-browser.homeModules.beta
          ]
          ++ mkHomeModules hostName username
          ++ [
            # NixOS customises glibc-locales through i18n.glibcLocales. Keep the
            # build-only standalone evaluation aligned with that locale config.
            {
              i18n.glibcLocales = self.nixosConfigurations.${hostName}.config.i18n.glibcLocales;
            }
          ];
        };

      # NixOS with Home Manager as a module.
      mkHost =
        hostName:
        let
          host = hosts.${hostName};
        in
        nixpkgs.lib.nixosSystem {
          inherit (host) system;
          specialArgs = {
            inherit inputs;
            userNames = host.users;
          }

          // repoPkgsFor host.system;
          modules = [
            # Package overlays must be applied through the NixOS module system.
            {
              nixpkgs.overlays = [
                nix-cachyos-kernel.overlays.pinned
              ];

              # Make the flake inputs available as global `nix run` aliases.
              nix.registry = {
                nixpkgs-unstable.flake = inputs.nixpkgs-unstable;
                nyxpkgs.flake = inputs.nyxpkgs;
                nyxpkgs-unstable.flake = inputs.nyxpkgs-unstable;
                nurpkgs.flake = inputs.nurpkgs;
              };
            }

            ./configuration.nix
            ./hosts/${hostName}/hardware-configuration.nix
          ]
          ++ importNixFiles ./hosts/${hostName}/system
          ++ nixpkgs.lib.concatMap (username: importNixFiles ./users/${username}/system) host.users
          ++ nixpkgs.lib.concatMap (profile: desktopProfiles.${profile}.systemModules) (profilesForHost host)
          ++ [
            lanzaboote.nixosModules.lanzaboote
            home-manager.nixosModules.home-manager
            cachyosSettingsModule

            {
              home-manager = {
                # Use the global package set for Home Manager users on this host.
                useGlobalPkgs = true;
                # Keep HM packages in the user's profile; the embedded NixOS
                # module is the sole activation owner on this host.
                useUserPackages = true;

                extraSpecialArgs = {
                  inherit inputs;
                }
                // repoPkgsFor host.system;
                sharedModules = [ zen-browser.homeModules.beta ];
                users = nixpkgs.lib.genAttrs host.users (username: {
                  imports = mkHomeModules hostName username;
                  _module.args.username = username;
                });
              };
            }
          ];
        };

      baseHooks = {
        check-merge-conflicts.enable = true;
        detect-private-keys.enable = true;
        # Existing files have findings; keep these audits opt-in until the
        # current baseline is cleaned up.
        deadnix = {
          enable = true;
          stages = [ "manual" ];
        };
        # `nix fmt` runs this formatter; commits and flake checks stay
        # non-mutating.
        nixfmt = {
          enable = true;
          stages = [ "manual" ];
        };
        statix = {
          enable = true;
          stages = [ "manual" ];
        };
      };
      languageHooks = {
        rust = {
          rustfmt = {
            enable = true;
            stages = [ "manual" ];
            settings.check = true;
          };
          clippy = {
            enable = true;
            stages = [ "manual" ];
          };
        };
        lua = {
          stylua = {
            enable = true;
            stages = [ "manual" ];
          };
          luacheck = {
            enable = true;
            stages = [ "manual" ];
          };
        };
        c = {
          clang-format = {
            enable = true;
            stages = [ "manual" ];
          };
        };
      };

      mkPreCommit =
        {
          system,
          src,
          languages ? [ ],
          hooks ? { },
        }:
        let
          selectedHooks = nixpkgs.lib.foldl' (acc: language: acc // languageHooks.${language}) { } languages;
        in
        inputs.git-hooks-nix.lib.${system}.run {
          inherit src;
          hooks = baseHooks // selectedHooks // hooks;
        };

      preCommitCheck =
        system:
        mkPreCommit {
          inherit system;
          src = self;
        };
    in
    {
      homeConfigurations.${defaultUser} = mkHome defaultHost defaultUser;

      nixosConfigurations = nixpkgs.lib.mapAttrs (hostName: _: mkHost hostName) hosts;

      # Other flakes can opt into language hooks with lib.mkPreCommit.
      lib.mkPreCommit = mkPreCommit;

      checks = forEachSystem (system: {
        pre-commit = preCommitCheck system;
      });

      formatter = forEachSystem (system: self.checks.${system}.pre-commit.formatter);

      devShells = forEachSystem (system: {
        default =
          let
            hooks = self.checks.${system}.pre-commit;
          in
          nixpkgs.legacyPackages.${system}.mkShell {
            inherit (hooks) shellHook;
            buildInputs = hooks.enabledPackages;
          };
      });
    };
}
