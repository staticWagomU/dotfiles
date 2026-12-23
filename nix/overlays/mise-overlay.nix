# nixpkgs の mise が 2026.12.0 以上になったら消す（NixOS/nixpkgs#605148）
final: prev:
let
  version = "2026.12.0";
  asset =
    {
      aarch64-darwin = {
        name = "macos-arm64";
        hash = "sha256-AjbUvUhlZEt5eWeePJMMRf+LVIY1uNaNoH8uLCgq+r0=";
      };
      x86_64-linux = {
        name = "linux-x64-musl";
        hash = "sha256-nGsH92GekNhEfeazKWmPppKmK+yGMZy0cJ+G+raCLcM=";
      };
      aarch64-linux = {
        name = "linux-arm64-musl";
        hash = "sha256-7KSLxr95qiqyNceWScKh2JQwITF3BsEyEMA89LViTOM=";
      };
    }
    .${prev.stdenv.hostPlatform.system};
in
{
  mise = prev.runCommand "mise-${version}" { meta.mainProgram = "mise"; } ''
    install -Dm755 ${
      prev.fetchurl {
        url = "https://github.com/jdx/mise/releases/download/v${version}/mise-v${version}-${asset.name}";
        inherit (asset) hash;
      }
    } $out/bin/mise
  '';
}
