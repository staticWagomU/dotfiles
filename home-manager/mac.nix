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
  homeDir = config.home.homeDirectory;
  scriptsDir = "${homeDir}/.claude/scripts";
in
{
  home.sessionVariables = {
    SHELL = "${pkgs.fish}/bin/fish";
  };

  # macOS specific CLI tools (migrated from Homebrew)
  home.packages = with pkgs; [
    # Modern CLI utilities
    eza # Modern replacement for ls
    lnav # Log file navigator
    tmux # Terminal multiplexer
    tree # Directory tree viewer
    zellij # Modern terminal workspace

    python313Packages.mlx

    # Database tools
    duckdb # Analytical database

    # Development tools
    terminal-notifier # macOS notifications from CLI
    swiftformat # Swift code formatter
    tbls # Database documentation tool
    murex # Typed shell

    # Build tools & languages
    gcc # GNU Compiler Collection
    openjdk21 # Java Development Kit 21
    lilypond # Music engraving
    portaudio # Audio I/O library

    # AI / ML
    ollama # Local LLM runner

    # Containers (migrated from Homebrew)
    colima # Container runtime
    devcontainer # Dev Container CLI
    docker # Docker CLI
    docker-compose # Docker Compose
    beads # Issue tracker for coding agents
  ];

  home.activation.karabiner = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    karabiner_json="$HOME/.config/karabiner/karabiner.json"
    if [ -f "$karabiner_json" ]; then
      ${pkgs.python3}/bin/python3 \
        "${homeDir}/dotfiles/config/karabiner/sync-karabiner.py" \
        "$karabiner_json"
    fi
  '';

  # launchd agents for journal automation
  launchd.agents = {
    claude-journal-watcher = {
      enable = false;
      config = {
        Label = "com.user.claude-journal-watcher";
        ProgramArguments = [
          "/bin/bash"
          "-c"
          "exec ${scriptsDir}/watch-and-save.sh"
        ];
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/tmp/claude-journal-watcher.log";
        StandardErrorPath = "/tmp/claude-journal-watcher.error.log";
        EnvironmentVariables = {
          PATH = "/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin";
          HOME = homeDir;
        };
        ThrottleInterval = 10;
      };
    };

    codex-journal-watcher = {
      enable = false;
      config = {
        Label = "com.user.codex-journal-watcher";
        ProgramArguments = [
          "/bin/bash"
          "-c"
          "exec ${scriptsDir}/codex-watch-and-save.sh"
        ];
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/tmp/codex-journal-watcher.log";
        StandardErrorPath = "/tmp/codex-journal-watcher.error.log";
        EnvironmentVariables = {
          PATH = "/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin";
          HOME = homeDir;
        };
        ThrottleInterval = 10;
      };
    };

    daily-harvest = {
      enable = false; # 手元で launchctl disable 済み。有効のままだと反映が最後で失敗する
      config = {
        Label = "com.user.daily-harvest";
        ProgramArguments = [
          "/bin/bash"
          "-c"
          "exec ${scriptsDir}/daily-harvest.sh"
        ];
        StartCalendarInterval = [
          {
            Hour = 0;
            Minute = 5;
          }
        ];
        StandardOutPath = "/tmp/daily-harvest.log";
        StandardErrorPath = "/tmp/daily-harvest.error.log";
        EnvironmentVariables = {
          PATH = "${homeDir}/.local/bin:/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin";
          HOME = homeDir;
        };
      };
    };

    corrections-review = {
      enable = true;
      config = {
        Label = "com.user.corrections-review";
        ProgramArguments = [
          "/usr/bin/python3"
          "-IB"
          "${homeDir}/.ai/MyLife/corrections-review/corrections_review.py"
        ];
        StartCalendarInterval = [
          {
            Weekday = 1;
            Hour = 6;
            Minute = 0;
          }
        ];
        StandardOutPath = "${homeDir}/.ai/MyLife/corrections-review/run.log";
        StandardErrorPath = "${homeDir}/.ai/MyLife/corrections-review/run.log";
        WorkingDirectory = "${homeDir}/MyLife";
        EnvironmentVariables = {
          PATH = "/usr/local/bin:/usr/bin:/bin:${homeDir}/.local/bin";
          HOME = homeDir;
        };
      };
    };
  };
}
