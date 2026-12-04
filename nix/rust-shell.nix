# A dev shell whose packages carry rustc also carries rust-analyzer, and
# RUST_SRC_PATH points it at the std sources of the same nixpkgs, so an
# editor resolves std without a per-repository override (root V37). Takes
# mkShell's arguments and returns them. rustc and rust-analyzer are found
# by pname, so an overlay's rebuild still counts; a rust-analyzer the
# caller lists is not added twice, and a RUST_SRC_PATH it sets wins.
pkgs: args:
let
  packages = args.packages or [ ];
  has = name: builtins.any (p: builtins.isAttrs p && (p.pname or null) == name) packages;
in
if has "rustc" then
  {
    RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
  }
  // args
  // {
    packages = packages ++ pkgs.lib.optional (!has "rust-analyzer") pkgs.rust-analyzer;
  }
else
  args
