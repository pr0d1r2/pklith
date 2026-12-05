# lib.devShell on this repository (flake.nix `checks`, T61): its tools are
# on PATH, and its hook rule holds on a repository with and without
# `hk.pkl` (V22). A shell with rustc carries rust-analyzer and
# RUST_SRC_PATH, once even when the caller lists rust-analyzer; a shell
# without rustc gains neither, and a rust-analyzer the caller lists there
# passes through (V37, T78). `rust` is the shell given rustc, `listed` the
# one given rustc and rust-analyzer, `alone` the one given rust-analyzer.
# scripts/package-nix.sh builds it.
{
  pkgs,
  shell,
  rust,
  listed,
  alone,
}:
let
  count = name: s: pkgs.lib.count (p: (p.pname or null) == name) s.nativeBuildInputs;
  v37 = msg: ok: pkgs.lib.assertMsg ok "devshell: ${msg} (V37)";
  analyzer = pkgs.lib.findFirst (p: (p.pname or null) == "rust-analyzer") null rust.nativeBuildInputs;
in
assert v37 "rust-analyzer without rustc" (count "rust-analyzer" shell == 0);
assert v37 "RUST_SRC_PATH without rustc" (!(shell ? RUST_SRC_PATH));
assert v37 "no rust-analyzer with rustc" (count "rust-analyzer" rust == 1);
assert v37 "no RUST_SRC_PATH with rustc" (rust ? RUST_SRC_PATH);
assert v37 "rust-analyzer twice when listed" (count "rust-analyzer" listed == 1);
assert v37 "listed rust-analyzer dropped without rustc" (count "rust-analyzer" alone == 1);
assert v37 "RUST_SRC_PATH added without rustc" (!(alone ? RUST_SRC_PATH));
pkgs.runCommand "pklith-devshell" { nativeBuildInputs = shell.nativeBuildInputs; } ''
  export HOME="$TMPDIR"
  for tool in hk pkl git pklith shellcheck sherd; do
    command -v "$tool" >/dev/null || { echo "devshell: $tool is not on PATH" >&2; exit 1; }
  done
  ${analyzer}/bin/rust-analyzer --version
  [ -f "${rust.RUST_SRC_PATH}/core/src/lib.rs" ] || { echo "devshell: RUST_SRC_PATH holds no std sources (V37)" >&2; exit 1; }
  cat >hook.sh <<'HOOK'
  ${shell.shellHook}
  HOOK
  git init -q bare && mkdir bare/.githooks
  (cd bare && . ../hook.sh)
  [ -z "$(git -C bare config --local core.hooksPath)" ] || { echo "devshell: hooks on without hk.pkl (V22)" >&2; exit 1; }
  touch bare/hk.pkl
  (cd bare && . ../hook.sh)
  [ "$(git -C bare config --local core.hooksPath)" = .githooks ] || { echo "devshell: hooks off with hk.pkl" >&2; exit 1; }
  touch $out
''
