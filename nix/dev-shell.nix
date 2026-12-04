# The dev shell a pklith consumer enters (root §C, §I): hk, pkl, git and
# pklith, plus every package its generated `nix/pklith.nix` names, all from
# pklith's pinned catalog so the tools are the ones pklith was proven
# against. Hooks are switched on only once `hk.pkl` exists, so no stub
# config ever gates a commit (V22); `pklith seed` writes the tracked
# `.githooks/` they point at. With rustc among the packages the shell also
# carries rust-analyzer and RUST_SRC_PATH (nix/rust-shell.nix, V37).
# flake.nix `lib.devShell` is this file.
{
  self,
  systems,
  nix-cargo-release,
}:
{
  pkgs,
  src,
  packages ? [ ],
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  supported =
    self.legacyPackages.${system}
      or (throw "pklith: lib.devShell supports ${builtins.concatStringsSep ", " systems}, not ${system}");
  shellPkgs = pkgs.extend nix-cargo-release.overlays.default;
  catalog = supported.catalog // {
    cargo-release = shellPkgs.cargo-release;
  };
  generated = src + "/nix/pklith.nix";
in
shellPkgs.mkShell (
  import ./rust-shell.nix shellPkgs {
    packages = [
      catalog.hk
      catalog.pkl
      catalog.git
      self.packages.${system}.default
    ]
    ++ (if builtins.pathExists generated then import generated catalog else [ ])
    ++ packages;
    shellHook = ''
      if [ -f hk.pkl ] && [ -d .githooks ] && [ "$(git config --local core.hooksPath)" != .githooks ]; then
        git config --local core.hooksPath .githooks
      fi
    '';
  }
)
