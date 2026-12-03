{
  pkgs,
  lib,
  user,
  config,
  ...
}:
{
  imports = [
    ./shared.nix
    ./gui.nix
  ];

  sops = {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSopsFile = ../../secrets/secrets.yaml;
    secrets = {
      "ssh/id_github_felixmaximilian" = {
        path = "${config.home.homeDirectory}/.ssh/id_github_felixmaximilian";
        mode = "0600";
      };
      "ssh/yaak_gpu_cluster" = {
        path = "${config.home.homeDirectory}/.ssh/yaak_gpu_cluster";
        mode = "0600";
      };
    };
  };

  home = {
    username = user;
    homeDirectory = "/Users/${user}";
    packages = with pkgs; [
      whatsapp-for-mac
      google-chrome
      chatgpt
      bitwarden-desktop
      slack
      # telegram-desktop
      # rerun
    ];
  };

  home.file = {
    ".ssh/id_github_felixmaximilian.pub".source =
      ../../secrets/public_keys/id_github_felixmaximilian.pub;
    ".ssh/yaak_gpu_cluster.pub".source = ../../secrets/public_keys/yaak_gpu_cluster.pub;
  };

  programs = {
    # Avoid retrying a panicking Atuin history job after a terminal hangup.
    atuin.enableNushellIntegration = false;
    nushell.extraConfig = lib.mkOrder 2000 ''
      source ${
        let
          atuin = config.programs.atuin;
          asyncHistoryEnd = lib.concatStringsSep "\n" [
            "    if (version).minor >= 104 or (version).major > 0 {"
            "        job spawn {"
            "            ^atuin history end --hook $'--exit=($env.LAST_EXIT_CODE)' -- $env.ATUIN_HISTORY_ID | complete"
            "        } | ignore"
            "    } else {"
            "        do { atuin history end --hook $'--exit=($last_exit)' -- $env.ATUIN_HISTORY_ID } | complete"
            "    }"
          ];
          syncHistoryEnd = "    ^atuin history end --hook $'--exit=($last_exit)' -- $env.ATUIN_HISTORY_ID | complete | ignore";
        in
        pkgs.runCommand "atuin-nushell-config.nu"
          { nativeBuildInputs = [ pkgs.writableTmpDirAsHomeHook ]; }
          ''
            ${lib.getExe atuin.package} init nu ${lib.escapeShellArgs atuin.flags} > "$out"
            substituteInPlace "$out" --replace-fail \
              ${lib.escapeShellArg asyncHistoryEnd} \
              ${lib.escapeShellArg syncHistoryEnd}
          ''
      }
    '';

    ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = {
        "*github.com" = {
          IdentityFile = "~/.ssh/id_github_felixmaximilian";
          AddKeysToAgent = "yes";
        };
        "luna" = {
          HostName = "192.168.178.81";
          User = "max";
          IdentityFile = "~/.ssh/id_github_felixmaximilian";
          IdentitiesOnly = true;
        };
        "luna.tailscale" = {
          HostName = "luna.tail1b8446.ts.net";
          User = "max";
          IdentityFile = "~/.ssh/id_github_felixmaximilian";
          IdentitiesOnly = true;
        };
        "*.ml *.kit" = {
          IdentityFile = "~/.ssh/yaak_gpu_cluster";
          ForwardAgent = true;
          AddKeysToAgent = "yes";
          UseKeychain = "yes";
          AddressFamily = "inet";
          Compression = true;
          ControlMaster = "auto";
          ControlPath = "~/.ssh/master-%r@%h:%p.socket";
          ControlPersist = "60m";
        };
        "*" = {
          ServerAliveInterval = 120;
          ServerAliveCountMax = 3;
          SetEnv.TERM = "xterm-256color";
        };
        "aboutblank.ml".HostName = "192.168.207.247";
        "renate.ml".HostName = "192.168.207.246";
        "berghain.ml".HostName = "192.168.207.244";
        "tresor.ml".HostName = "192.168.207.242";
        "sisyphos.ml".HostName = "192.168.207.241";
        "kitkat.ml".HostName = "192.168.207.239";
        "delta-dev1.kit".HostName = "192.168.144.35";
        "delta-dev2.kit".HostName = "192.168.144.31";
        "delta-devkit.kit".HostName = "172.30.0.132";
        "delta-devcar-v2.kit" = {
          HostName = "172.30.0.154";
          User = "max";
        };
        "delta-emc1.kit".HostName = "172.30.0.40";
      };
    };

    aerospace = {
      enable = true;
      launchd.enable = true;
      settings = {
        # Home Manager's launchd agent owns startup (the module asserts this
        # must stay false), so only one instance runs.
        start-at-login = false;
        # Nested containers keep the parent's orientation. With flatten, N
        # windows then tile as N even columns instead of 1/2 + 1/4 + 1/4.
        enable-normalization-opposite-orientation-for-nested-containers = false;
        mode.main.binding = {
          alt-enter = "exec-and-forget open -n -a ghostty";
          alt-o = "exec-and-forget open -n -b com.google.Chrome";
          alt-q = "close --quit-if-last-window";
          alt-slash = "layout tiles horizontal vertical";
          alt-comma = "layout accordion horizontal vertical";
          # AeroSpace's own fullscreen: fills the monitor but stays in the
          # workspace tree, so toggling off restores the previous tile.
          alt-f = "fullscreen";
          # Un-nest the current workspace's tree (also on service mode "r").
          alt-shift-r = "flatten-workspace-tree";
          alt-h = "focus --boundaries all-monitors-outer-frame --boundaries-action stop left";
          alt-j = "focus --boundaries all-monitors-outer-frame --boundaries-action stop down";
          alt-k = "focus --boundaries all-monitors-outer-frame --boundaries-action stop up";
          alt-l = "focus --boundaries all-monitors-outer-frame --boundaries-action stop right";
          alt-shift-h = "move left";
          alt-shift-j = "move down";
          alt-shift-k = "move up";
          alt-shift-l = "move right";
          alt-shift-minus = "resize smart -50";
          alt-shift-equal = "resize smart +50";
          alt-1 = "workspace 1";
          alt-2 = "workspace 2";
          alt-3 = "workspace 3";
          alt-4 = "workspace 4";
          alt-5 = "workspace 5";
          alt-6 = "workspace 6";
          alt-7 = "workspace 7";
          alt-8 = "workspace 8";
          alt-9 = "workspace 9";
          alt-0 = "workspace 10";
          alt-shift-1 = "move-node-to-workspace 1";
          alt-shift-2 = "move-node-to-workspace 2";
          alt-shift-3 = "move-node-to-workspace 3";
          alt-shift-4 = "move-node-to-workspace 4";
          alt-shift-5 = "move-node-to-workspace 5";
          alt-shift-6 = "move-node-to-workspace 6";
          alt-shift-7 = "move-node-to-workspace 7";
          alt-shift-8 = "move-node-to-workspace 8";
          alt-shift-9 = "move-node-to-workspace 9";
          alt-shift-0 = "move-node-to-workspace 10";
          alt-tab = "workspace-back-and-forth";
          alt-shift-tab = "move-workspace-to-monitor --wrap-around next";
          alt-shift-f = "macos-native-fullscreen";
          alt-shift-semicolon = "mode service";
        };
        mode.service.binding = {
          esc = [
            "reload-config"
            "mode main"
          ];
          r = [
            "flatten-workspace-tree"
            "mode main"
          ];
          f = [
            "layout floating tiling"
            "mode main"
          ];
          backspace = [
            "close-all-windows-but-current"
            "mode main"
          ];
          alt-shift-h = [
            "join-with left"
            "mode main"
          ];
          alt-shift-j = [
            "join-with down"
            "mode main"
          ];
          alt-shift-k = [
            "join-with up"
            "mode main"
          ];
          alt-shift-l = [
            "join-with right"
            "mode main"
          ];
        };
        workspace-to-monitor-force-assignment = {
          "1" = [
            "^DELL .*"
            "^DELL P3222QE$"
            "^U32H85x$"
            "^PHL 346B1C$"
            "^DELL U2422H$"
            "^BenQ RD320U$"
            "built-in"
          ];
          "2" = [
            "^DELL .*"
            "^DELL P3222QE$"
            "^U32H85x$"
            "^PHL 346B1C$"
            "^DELL U2422H$"
            "^BenQ RD320U$"
            "built-in"
          ];
          "3" = [
            "^DELL .*"
            "^DELL P3222QE$"
            "^U32H85x$"
            "^PHL 346B1C$"
            "^BenQ RD320U$"
            "built-in"
          ];
          "4" = [
            "^DELL .*"
            "^DELL P3222QE$"
            "^U32H85x$"
            "^PHL 346B1C$"
            "^BenQ RD320U$"
            "built-in"
          ];
          "5" = [
            "^DELL .*"
            "^DELL P3222QE$"
            "^U32H85x$"
            "^PHL 346B1C$"
            "^BenQ RD320U$"
            "built-in"
          ];
          "6" = [
            "^DELL .*"
            "^DELL P3222QE$"
            "^U32H85x$"
            "^PHL 346B1C$"
            "^BenQ RD320U$"
            "built-in"
          ];
          "7" = [
            "^DELL P3222QE$"
            "built-in"
          ];
          "8" = [ "built-in" ];
          "9" = [ "built-in" ];
          "10" = [ "built-in" ];
        };
        on-window-detected = [
          {
            "if".app-id = "com.tinyspeck.slackmacgap";
            run = [ "move-node-to-workspace 9" ];
          }
          {
            "if".app-id = "com.spotify.client";
            run = [ "move-node-to-workspace 10" ];
          }
        ];
      };
    };

    ghostty.package = pkgs.ghostty-bin;
  };

  # Home Manager's agent launches the /nix/store bundle, whose path changes on
  # every aerospace upgrade. The app is ad-hoc signed with no Team ID, so macOS
  # keys Accessibility on path + code identity and the grant never survives.
  # Point the agent at the stable copy under ~/Applications instead, which is
  # byte-identical and is the bundle the grant is attached to.
  # The module sets `Program` (Home Manager wraps it in its own
  # `sh -c "wait4path … && exec <Program>"`), so override that key, not
  # ProgramArguments — the latter is appended as arguments and breaks the exec.
  launchd.agents.aerospace.config.Program =
    lib.mkForce "${config.home.homeDirectory}/Applications/Home Manager Apps/AeroSpace.app/Contents/MacOS/AeroSpace";

  # Ghostty's "Secure Keyboard Entry" menu toggle persists here. While secure
  # input is held, macOS drops Option-only global hotkeys, which kills every
  # AeroSpace binding whenever Ghostty is focused. Pin it off; password prompts
  # still get secure input via macos-auto-secure-input.
  targets.darwin.defaults."com.mitchellh.ghostty".SecureInput = false;

  stylix.fonts.sizes.terminal = 14;
}
