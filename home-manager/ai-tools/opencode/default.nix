{
  pkgs,
  nurPkgs,
  llmAgentsPkgs,
  mcp-servers-nix,
}:
let
  ai-prompts-path = ../ai-prompts;

  opencodeConfig = import ./opencode-config.nix {
    inherit pkgs mcp-servers-nix nurPkgs;
  };

  opencodeAgents = import ./agents.nix { inherit ai-prompts-path; };
in
{
  home.file.".opencode/CLAUDE.md".source = "${ai-prompts-path}/CLAUDE.md";
  home.file.".opencode/CLAUDE.md".force = true;

  xdg.configFile."opencode/opencode.json".source = opencodeConfig;
  xdg.configFile."opencode/opencode.json".force = true;

  programs.opencode = {
    enable = true;
    package = llmAgentsPkgs.opencode;
    # tui.json は管理しない（プラグインの追加で書き換わる）
  }
  // opencodeAgents;

  home.sessionVariables = import ./env.nix;
}
