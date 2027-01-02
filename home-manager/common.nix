{
  config,
  pkgs,
  inputs,
  username,
  hostname,
  system,
  ...
}:

let
  nodePkgs = pkgs.callPackage ../node2nix { inherit pkgs; };
  dotfilesDir = "${config.home.homeDirectory}/dotfiles";
  # 個人の働き方を含み、AIが直されるたびに書き換わるため、公開リポジトリには置かない
  agentInstructions = "${config.home.homeDirectory}/MyLife/ai/agents/global-instructions.md";
in
{
  imports = [
    inputs.agent-skills.homeManagerModules.default
    ./config-files.nix
    ./skills.nix
  ];

  home.username = username;
  home.homeDirectory = if pkgs.stdenv.isDarwin then "/Users/${username}" else "/home/${username}";

  home.packages = with pkgs; [
    git
    htop
    ripgrep
    gh
    ghq
    neovim
    emacs
    vim
    fish
    home-manager
    delta
    # aider-chat  # temporarily disabled due to texlive-bin-big-2025 build failure on macOS
    # peco
    fzf
    tree-sitter
    lazygit
    tokei
    zoxide
    fd
    yq
    # tailscale
    pik
    mise

    # font
    hackgen-nf-font
    intel-one-mono
    maple-mono.NF-unhinted

    awscli2
    devenv
    lftp
    meat
    inputs.nix-search-tv.packages.${system}.default
  ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.fish = {
    enable = true;
    plugins = [
      {
        name = "bass";
        src = pkgs.fishPlugins.bass.src;
      }
      {
        name = "fisher";
        src = inputs.fisher;
      }
      {
        name = "lophius";
        src = inputs.lophius;
      }
    ];
    # Keep interactive settings editable while Home Manager generates integrations.
    interactiveShellInit = ''
      source "${dotfilesDir}/config/fish/config.fish"
    '';
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  xdg.configFile."nvim" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotvim/nvim";
  };

  xdg.configFile."nvim-kawaii" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotvim/nvim-kawaii";
  };

  xdg.configFile."nvim-sub" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotvim/nvim-sub";
  };

  xdg.configFile."vim" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotvim/vim";
  };

  # Git config as a copy (not symlink)
  # home.file.".gitconfig".text = builtins.readFile ../config/.gitconfig_other;

  # Claude Code config (individual files, not the whole directory)
  # settings.json は管理しない（アプリやツールが書き換え、リンクが実ファイルに置き換わって反映が止まる）
  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink agentInstructions;
  home.file.".claude/statusline.sh".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/claude/statusline.sh";
  home.file.".claude/agents".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/claude/agents";
  home.file.".claude/commands".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/claude/commands";
  home.file.".claude/rules".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/claude/rules";
  home.file.".claude/scripts".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/claude/scripts";

  # Codex config (subset only; config.toml、hooks.json と動的データは管理しない)
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink agentInstructions;
  home.file.".codex/keybindings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/codex/keybindings.json";
  home.file.".codex/agents".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/codex/agents";

  # Gemini settings (auth情報は含めない)
  # home.file.".gemini/settings.json".source =
  #   config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/config/gemini/settings.json";

  # Git config initialization (copy if not exists, not symlink)
  # This allows gh auth login and other tools to write to ~/.gitconfig
  home.activation.gitconfig = config.lib.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -f ~/.gitconfig ]; then
          cat > ~/.gitconfig << 'EOF'
    # vi:syntax=.gitconfig:
    [include]
      path = ~/dotfiles/config/.gitconfig
    [ghq]
      root = ~/dev
    [commit]
      template = ~/dotfiles/config/.gitmessage
    EOF
          echo "Created ~/.gitconfig with include directive"
        fi
  '';

  # macOS: Install fonts to ~/Library/Fonts
  home.activation.fonts = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    if [ "$(uname -s)" = "Darwin" ]; then
      fonts_dir="$HOME/Library/Fonts"
      mkdir -p "$fonts_dir"

      # Link Maple Mono NF fonts
      for font in ${pkgs.maple-mono.NF-unhinted}/share/fonts/truetype/*.ttf; do
        if [ -f "$font" ]; then
          font_name=$(basename "$font")
          target="$fonts_dir/$font_name"
          if [ ! -L "$target" ]; then
            ln -sf "$font" "$target"
            echo "Linked $font_name"
          fi
        fi
      done
    fi
  '';

  home.stateVersion = "24.05";
}
