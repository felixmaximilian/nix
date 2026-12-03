{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable?shallow=1";
    nixpkgs-master.url = "github:nixos/nixpkgs/master?shallow=1";
    # Pinned to the pre-2026-06-30 nixpkgs rev for packages that regress on
    # newer unstable: bitwarden-desktop (newer ships on EOL electron-39) and
    # iosevka (34.7.0 fails to build from source on darwin, Abort trap 6).
    nixpkgs-pinned.url = "github:nixos/nixpkgs/b3da656039dc7a6240f27b2ef8cc6a3ef3bccae7";
    darwin = {
      url = "github:nix-darwin/nix-darwin?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli/nix-homebrew?shallow=1";

    llm-agents = {
      url = "github:numtide/llm-agents.nix?shallow=1";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
      };
    };

    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # TODO: https://github.com/NixOS/nixpkgs/pull/484661
    lumen = {
      url = "github:jnsahaj/lumen?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:mic92/sops-nix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    systems.url = "github:nix-systems/default?shallow=1";
  };

  nixConfig = {
    extra-substituters = [
      "https://cache.numtide.com"
      "https://claude-code.cachix.org"
    ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk="
    ];
  };

  outputs =
    inputs@{
      self,
      darwin,
      nixpkgs,
      nixpkgs-master,
      nixpkgs-pinned,
      home-manager,
      llm-agents,
      claude-code,
      deploy-rs,
      lumen,
      stylix,
      treefmt-nix,
      systems,
      ...
    }:
    let
      user = "max";
      mkPkgs =
        { system }:
        let
          pkgsMaster = import nixpkgs-master {
            inherit system;
            config.allowUnfree = true;
          };
          pkgsPinned = import nixpkgs-pinned {
            inherit system;
            config.allowUnfree = true;
          };
        in
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [
            (_: _prev: {
              inherit (pkgsMaster) chatgpt;
              inherit (pkgsPinned) bitwarden-desktop iosevka;
            })
          ];
        };
      eachSystem = f: nixpkgs.lib.genAttrs (import systems) (system: f nixpkgs.legacyPackages.${system});
      treefmtEval = eachSystem (pkgs: treefmt-nix.lib.evalModule pkgs ./treefmt.nix);
    in
    {
      darwinConfigurations = {
        mbp = darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          specialArgs = inputs // {
            inherit user;
          };
          modules = [ ./modules/darwin.nix ];
        };
      };

      homeConfigurations = {
        "${user}@Maximilians-MacBook-Air" =
          let
            system = "aarch64-darwin";
            pkgs = mkPkgs { inherit system; };
          in
          home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            extraSpecialArgs = {
              inherit
                user
                llm-agents
                claude-code
                lumen
                stylix
                ;
            };
            modules = [
              ./modules/home/darwin.nix
              inputs."sops-nix".homeManagerModule
            ];
          };

        "${user}@Maxs-Yaak-Device" =
          let
            system = "aarch64-darwin";
            pkgs = mkPkgs { inherit system; };
          in
          home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            extraSpecialArgs = {
              inherit
                user
                llm-agents
                claude-code
                lumen
                stylix
                ;
            };
            modules = [
              ./modules/home/darwin.nix
              inputs."sops-nix".homeManagerModule
            ];
          };

        "${user}@arch" =
          let
            system = "x86_64-linux";
            pkgs = mkPkgs { inherit system; };
          in
          home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            extraSpecialArgs = {
              inherit
                user
                llm-agents
                claude-code
                lumen
                stylix
                ;
            };
            modules = [ ./modules/home/arch.nix ];
          };
      }
      // nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system:
        let
          pkgs = mkPkgs { inherit system; };
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit
              user
              llm-agents
              claude-code
              lumen
              stylix
              ;
          };
          modules = [
            ./modules/home/shared.nix
            ./modules/home/linux.nix
          ];
        }
      );

      deploy = {
        sshUser = user;
        remoteBuild = true;
        nodes =
          let
            mkNode = system: hostname: {
              inherit hostname;
              profiles.home = {
                inherit user;
                path = deploy-rs.lib.${system}.activate.home-manager self.homeConfigurations.${system};
              };
            };
            mkDeltaNode = mkNode "aarch64-linux";
            mkMlNode = mkNode "x86_64-linux";
          in
          {
            delta-emc1 = mkDeltaNode "delta-emc1.kit";
            delta-dev1 = mkDeltaNode "delta-dev1.kit";
            delta-dev2 = mkDeltaNode "delta-dev2.kit";
            delta-devcar-v2 = mkDeltaNode "delta-devcar-v2.kit";
            aboutblank = mkMlNode "aboutblank.ml";
            renate = mkMlNode "renate.ml";
            berghain = mkMlNode "berghain.ml";
            tresor = mkMlNode "tresor.ml";
            sisyphos = mkMlNode "sisyphos.ml";
            kitkat = mkMlNode "kitkat.ml";
          };
      };

      formatter = eachSystem (pkgs: treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);
      checks = eachSystem (pkgs: {
        formatting = treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.check self;
      });
    };
}
