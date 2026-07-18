{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs, ... }:
    let
      forEachSystem = nixpkgs.lib.genAttrs [
        "x86_64-darwin"
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];

      # Single source of truth for the package definition; reused by
      # packages.default, apps.default, and checks.default.
      mkPackage = pkgs:
        pkgs.buildGoModule rec {
          pname = "agentskills-manager";
          version = "0.0.0";

          src = ./.;

          # Bumped by `task release VERSION=vX.Y.Z` — see scripts/release.sh.
          # To re-pin manually: set to lib.fakeHash, run `nix build`,
          # copy the suggested hash back here.
          vendorHash = "sha256-c8ncCvckHEGT5qlzMzQubiuP5Ars0z9zNMQmV8q3mp4=";

          subPackages = [ "cmd/asm" ];

          ldflags = [
            "-s" "-w"
            "-X github.com/anverse/agentskills-manager/internal/buildinfo.Version=${version}"
            "-X github.com/anverse/agentskills-manager/internal/buildinfo.Commit=nix"
            "-X github.com/anverse/agentskills-manager/internal/buildinfo.Date=1970-01-01T00:00:00Z"
          ];

          meta = with pkgs.lib; {
            description = "Package manager for agentskills";
            homepage = "https://github.com/anverse/agentskills-manager";
            license = licenses.asl20;
            mainProgram = "asm";
          };
        };
    in
    {
      devShells = forEachSystem (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              go
              go-task
              goreleaser
            ];
          };
        }
      );

      packages = forEachSystem (system:
        let pkgs = nixpkgs.legacyPackages.${system}; in
        {
          default = mkPackage pkgs;
          agentskills-manager = mkPackage pkgs;
        }
      );

      apps = forEachSystem (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/asm";
        };
      });

      checks = forEachSystem (system:
        let pkgs = nixpkgs.legacyPackages.${system}; in
        {
          default = mkPackage pkgs;
        }
      );
    };
}
