{
  description = "My nix-darwin and Home Manager configuration";

  inputs = {
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    # Pin to a release tag so `just up` does not advance the secrets module to
    # unreviewed commits silently.
    agenix = {
      url = "github:ryantm/agenix/0.18.0";
      inputs = {
        nixpkgs.follows = "nixpkgs-darwin";
        darwin.follows = "nix-darwin";
        home-manager.follows = "home-manager";
      };
    };

    nix-index-database = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    mysecrets = {
      url = "git+ssh://git@github.com/maolonglong/nix-secrets.git?shallow=1";
      flake = false;
    };

    mynur = {
      url = "github:maolonglong/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs-darwin,
    nix-darwin,
    home-manager,
    nix-index-database,
    git-hooks,
    ...
  }: let
    inherit (nixpkgs-darwin) lib;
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
      linuxPkgs = import nixpkgs-darwin {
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
      pkgs = nixpkgs-darwin.legacyPackages.${system};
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

    # Facts each host must keep. They are spelled out here instead of derived
    # from hosts/, so drift in hosts/ or flake builders fails `nix flake check`.
    # These attrsets also name the exported configurations, so none can exist
    # without expectations.
    darwinHosts = {
      personal-mba = {
        username = "chensl";
        hostname = "chensl-mba";
        managesGitAndSsh = true;
        allowsInternalConfig = false;
      };
      work-mbp = {
        profile = "common/work";
        username = "bytedance";
        hostname = "CRWQCPJC7G";
        managesGitAndSsh = true;
        allowsInternalConfig = true;
      };
      work-mini = {
        profile = "common/work";
        username = "bytedance";
        hostname = "F24PQGGXPJ";
        managesGitAndSsh = true;
        allowsInternalConfig = true;
      };
    };

    linuxHomes = {
      orb-dev = {
        host = "orb-dev";
        system = "aarch64-linux";
        username = "user";
        managesGit = true;
        allowsInternalConfig = false;
      };
      "dev@x86_64-linux" = {
        host = "linux-dev";
        system = "x86_64-linux";
        username = "dev";
        managesGit = true;
        allowsInternalConfig = false;
      };
      "dev@aarch64-linux" = {
        host = "linux-dev";
        system = "aarch64-linux";
        username = "dev";
        managesGit = true;
        allowsInternalConfig = false;
      };
    };
  in {
    darwinConfigurations = lib.mapAttrs mkDarwin darwinHosts;

    homeConfigurations = lib.mapAttrs (_: cfg: mkLinuxHome cfg.host cfg.system) linuxHomes;

    checks = forAllSystems (system: let
      pkgs = nixpkgs-darwin.legacyPackages.${system};
    in
      {pre-commit-check = preCommitChecks.${system};}
      // import ./checks.nix {inherit self pkgs darwinHosts linuxHomes;});

    formatter = forAllSystems (system: nixpkgs-darwin.legacyPackages.${system}.alejandra);

    devShells = forAllSystems (system: let
      pkgs = nixpkgs-darwin.legacyPackages.${system};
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
