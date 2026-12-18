{
  description = "My nix-darwin and Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pin to a release tag so `just up` does not advance the secrets module to
    # unreviewed commits silently.
    agenix = {
      url = "github:ryantm/agenix/0.18.0";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        darwin.follows = "nix-darwin";
        home-manager.follows = "home-manager";
      };
    };

    nix-index-database = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mysecrets = {
      url = "git+ssh://git@github.com/maolonglong/nix-secrets.git?shallow=1";
      flake = false;
    };

    mynur = {
      url = "github:maolonglong/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    nix-darwin,
    home-manager,
    nix-index-database,
    git-hooks,
    ...
  }: let
    inherit (nixpkgs) lib;
    darwinSystem = "aarch64-darwin";
    supportedSystems = [
      "aarch64-darwin"
      "x86_64-linux"
      "aarch64-linux"
    ];
    forAllSystems = lib.genAttrs supportedSystems;

    mkDarwin = name: {profile ? name, ...}: let
      myvars = import ./hosts/${profile}/vars.nix;
      specialArgs = {inherit inputs myvars;};
    in
      nix-darwin.lib.darwinSystem {
        inherit specialArgs;
        modules = [
          {
            nixpkgs = {
              hostPlatform = darwinSystem;
              config.allowUnfree = true;
            };
          }

          ./modules/darwin
          nix-index-database.darwinModules.nix-index

          home-manager.darwinModules.home-manager
          {
            home-manager = {
              verbose = true;
              backupFileExtension = "hm_bak~";
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = specialArgs;
              users.${myvars.username}.imports = [
                ./home/base
                ./home/darwin
                ./hosts/${profile}/home.nix
              ];
            };
          }

          ./hosts/${name}
        ];
      };

    # A standalone Linux Home Manager host is `hosts/<name>/`: `vars.nix` and `home.nix`.
    mkLinuxHome = name: linuxSystem: let
      myvars = import ./hosts/${name}/vars.nix;
      linuxPkgs = import nixpkgs {
        system = linuxSystem;
        config.allowUnfree = true;
      };
    in
      home-manager.lib.homeManagerConfiguration {
        pkgs = linuxPkgs;
        extraSpecialArgs = {inherit inputs myvars;};
        modules = [
          ./home/base
          ./home/linux
          ./hosts/${name}/home.nix
          {
            home = {
              inherit (myvars) username;
              homeDirectory = "/home/${myvars.username}";
            };
          }
        ];
      };

    preCommitChecks = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      git-hooks.lib.${system}.run {
        src = ./.;
        package = pkgs.prek;
        hooks = {
          alejandra.enable = true;
          deadnix.enable = true;
          statix.enable = true;
          typos = {
            enable = true;
            settings = {
              write = true;
              configPath = "./.typos.toml";
            };
          };
          taplo.enable = true;
          gitleaks = {
            enable = true;
            name = "Detect hardcoded secrets";
            # Scan the source tree. git-hooks' default args target `gitleaks git`
            # and include `--pre-commit`, which `gitleaks dir` rejects.
            entry = "${pkgs.gitleaks}/bin/gitleaks dir --redact --verbose";
            args = lib.mkForce [];
            pass_filenames = false;
          };
        };
      });

    darwinHosts = {
      personal-mba = {};
      work-mbp.profile = "common/work";
      work-mini.profile = "common/work";
    };

    linuxHomes = {
      orb-dev = {
        host = "orb-dev";
        system = "aarch64-linux";
      };
      "dev@x86_64-linux" = {
        host = "linux-dev";
        system = "x86_64-linux";
      };
      "dev@aarch64-linux" = {
        host = "linux-dev";
        system = "aarch64-linux";
      };
    };
  in {
    darwinConfigurations = lib.mapAttrs mkDarwin darwinHosts;

    homeConfigurations = lib.mapAttrs (_: cfg: mkLinuxHome cfg.host cfg.system) linuxHomes;

    checks = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      {pre-commit-check = preCommitChecks.${system};}
      // import ./checks {inherit self pkgs;});

    formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);

    devShells = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      default = pkgs.mkShell {
        packages = with pkgs; [
          alejandra
          deadnix
          gitleaks
          nil
          statix
          taplo
          typos
        ];
        inherit (preCommitChecks.${system}) shellHook;
      };
    });
  };
}
