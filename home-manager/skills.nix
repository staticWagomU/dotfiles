# スキルは 1 つずつリンクする。フォルダごとの同期（programs.agent-skills）は、
# 手元だけに置いたスキル（非公開のもの、各ツールが入れたもの）を消すので使わない
{ config, lib, ... }:

let
  skillsDir = "${config.home.homeDirectory}/dotfiles/config/agents/skills";
  skills = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../config/agents/skills);
  linkTo =
    dir:
    lib.mapAttrs' (
      name: _:
      lib.nameValuePair "${dir}/${name}" {
        source = config.lib.file.mkOutOfStoreSymlink "${skillsDir}/${name}";
        force = true;
      }
    );
in
{
  home.file =
    linkTo ".claude/skills" skills
    # Codex の grilling は別の版を手元に置いている
    // linkTo ".codex/skills" (removeAttrs skills [ "grilling" ]);
}
