# CachyOS (niri + Noctalia) work PC. Shared Linux config lives in linux.nix.
{ config, lib, pkgs, user, dotfiles, ... }:

let
  link = name: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/config/${name}";
in
{
  imports = [ ../linux.nix ../which-key.nix ];

  programs.zsh.shellAliases.hms =
    "home-manager switch --flake ~/dotfiles#cachyos --impure";

  # Nix zsh does not read Arch's /etc/zsh/zprofile, so session env (PATH,
  # XDG_DATA_DIRS) must come from home-manager. CachyOS drivers cover the GPU.
  targets.genericLinux.enable = true;
  targets.genericLinux.gpu.enable = false;

  # Apps in Docker (ADR 0004, 0006).
  xdg.configFile."apps".source = link "apps";
  home.sessionVariables.COMPOSE_FILE = "${config.xdg.configHome}/apps/compose.yaml";

  xdg.configFile."niri".source = link "niri";
  xdg.configFile."noctalia".source = link "noctalia";

  services.safeeyes.enable = true;

  # niri starts no SSH agent, so run one as a user unit. It also sets
  # SSH_AUTH_SOCK for the shell. home/.ssh/config adds keys to it on first use.
  services.ssh-agent.enable = true;

  # Warmer screen from sunset to sunrise (a user unit on graphical-session).
  # Oslo, from the system timezone. Noctalia's own night light stays off so
  # the two do not fight over the gamma.
  services.wlsunset = {
    enable = true;
    latitude = 59.9;
    longitude = 10.75;
    temperature = { day = 6500; night = 4000; };
  };

  # Finger rehab reminder: a notification every 4 hours of the session
  # (first one 4 hours after login). Critical, so it stays until dismissed.
  systemd.user.services.finger-rehab = {
    Unit.Description = "Finger rehab reminder";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.libnotify}/bin/notify-send -u critical -a Rehab "
        + "'Finger rehab' 'Get up and do your finger exercises.'";
    };
  };
  systemd.user.timers.finger-rehab = {
    Unit = {
      Description = "Finger rehab reminder every 4 hours";
      PartOf = [ "graphical-session.target" ];
    };
    Timer = { OnActiveSec = "4h"; OnUnitActiveSec = "4h"; };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Mimir daily run on the host: it needs the claude login (ADR 0004).
  systemd.user.services.mimir-daily = {
    Unit.Description = "Mimir daily idea run";
    Service = {
      Type = "oneshot";
      Environment = [ "MIMIR_CLAUDE=%h/.local/bin/claude" ];
      ExecStart = "/nix/var/nix/profiles/default/bin/nix run git+file://%h/code/lamp/mimir?ref=main -- run -db %h/.local/share/mimir/mimir.db";
      TimeoutStartSec = "2h";
    };
  };
  # Persistent: a missed run starts at next login.
  systemd.user.timers.mimir-daily = {
    Unit.Description = "Mimir daily idea run at 06:00";
    Timer = { OnCalendar = "*-*-* 06:00:00 Europe/Oslo"; Persistent = true; };
    Install.WantedBy = [ "timers.target" ];
  };

  # Runs claude -p for loppis "Beste kjøp".
  systemd.user.services.loppis-claude-helper = {
    Unit.Description = "loppis Claude helper";
    Service = {
      ExecStart = "/nix/var/nix/profiles/default/bin/nix run path:%h/code/lamp/loppis -- claude-helper -server http://127.0.0.1:8746";
      Restart = "always";
      RestartSec = "30s";
    };
    Install.WantedBy = [ "default.target" ];
  };

  # Keyboard-first audio, Bluetooth, network and music tools on
  # Mod+Shift+A/B/N/M
  # (config/niri/cfg/keybinds.kdl).
  home.packages = with pkgs; [
    wiremix bluetui networkmanager_dmenu fuzzel
    (symlinkJoin {
      name = "termusic";
      paths = [ termusic ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        for b in termusic termusic-server; do
          wrapProgram $out/bin/$b --set ALSA_PLUGIN_DIR ${pipewire}/lib/alsa-lib
        done
      '';
    })
  ];
  xdg.configFile."fuzzel".source = link "fuzzel";
  xdg.configFile."networkmanager-dmenu".source = link "networkmanager-dmenu";
  # WirePlumber 0.5 syntax.
  xdg.configFile."wireplumber".source = link "wireplumber";
  # EasyEffects mic preset (Flatpak): set autoload per device in the GUI.
  home.file.".var/app/com.github.wwmm.easyeffects/data/easyeffects/input/voice.json".source =
    link "easyeffects/input/voice.json";

  # termusic: a keyboard music and talk player, in a floating window (app id
  # termusic, config/niri/cfg/rules.kdl). In yazi, M opens it on the folder
  # yazi is in; Mod+Shift+M opens it on its own library folder. Its ALSA
  # library looks for the PipeWire plugin in its own store path, where there
  # is none, so point it at nix's PipeWire build. termusic rewrites its own
  # server.toml, so a setup script sets only resume (scripts/setup-termusic.sh).
  programs.yazi.keymap.mgr.prepend_keymap = [
    { on = "M"; run = ''shell --orphan -- alacritty --class termusic -e termusic "$PWD"''; desc = "Music: termusic on this folder"; }
  ];
  home.activation.setupTermusic = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=/usr/bin:/bin:$PATH
    ${../../scripts/setup-termusic.sh}
  '';

  # keyd, Alacritty, Docker and Tailscale come from pacman (no nix keyd, no
  # nix Alacritty, no nixGL); see scripts/setup-cachyos.sh.
  home.activation.setupCachyos = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=/usr/sbin:/sbin:/usr/bin:/bin:$PATH
    ${../../scripts/setup-cachyos.sh} \
      ${user} \
      ${../../system/keyd/default.conf} \
      ${../../system/greetd/config.toml} \
      ${../../system/wallpapers}
  '';

  # Debug full freezes: lockup panics, pstore crash logs, a 1 GB journal (ADR 0007). meidua only.
  home.activation.setupFreezeDebug = lib.hm.dag.entryAfter [ "setupCachyos" ] ''
    export PATH=/usr/bin:/bin:$PATH
    if [ "$(cat /proc/sys/kernel/hostname)" = meidua ]; then
      ${../../scripts/setup-freeze-debug.sh} ${../../system/freeze-debug}
    fi
  '';

  # Unlock the disk over Tailscale at boot (ADR 0007). meidua only.
  home.activation.setupRemoteUnlock = lib.hm.dag.entryAfter [ "setupCachyos" ] ''
    export PATH=/usr/bin:/bin:$PATH
    if [ "$(cat /proc/sys/kernel/hostname)" = meidua ]; then
      ${../../scripts/setup-remote-unlock.sh} ${../../system/remote-unlock}
    fi
  '';

  # Desktop apps from Flathub, per user, so they bring their own libraries
  # instead of adding packages to the host (ADR 0002). Find ids with
  # `flatpak search <name>`. Removing one does not uninstall it:
  # `flatpak uninstall --user <id>`. flatpak itself comes from pacman above.
  home.activation.setupFlatpak = let
    apps = [
      "com.calibre_ebook.calibre"
      "md.obsidian.Obsidian"
      "com.slack.Slack"
      "com.valvesoftware.Steam"
      "org.qbittorrent.qBittorrent"
      "com.github.wwmm.easyeffects"
      # gamescope for Steam games that need it (launch option
      # `gamescope ... -- %command%`). It did not keep Dota's cursor on one
      # monitor; game mode (Mod+Shift+G) does that.
      # The branch must match Steam's runtime (`flatpak info com.valvesoftware.Steam`).
      "org.freedesktop.Platform.VulkanLayer.gamescope//26.08"
      # FPS overlay: launch option `MANGOHUD=1 %command%`.
      "org.freedesktop.Platform.VulkanLayer.MangoHud//26.08"
    ];
  in lib.hm.dag.entryAfter [ "setupCachyos" ] ''
    export PATH=/usr/bin:/bin:$PATH
    ${../../scripts/setup-flatpak.sh} ${lib.escapeShellArgs apps}
  '';

  # Without these, calibre opens PDF and text files: it claims both. Apps also
  # write this file, so `force` replaces their copy on each switch.
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "application/pdf" = "firefox.desktop";
      "text/plain" = "org.neovim.nvim.desktop";
      "text/html" = "firefox.desktop";
      "application/xhtml+xml" = "firefox.desktop";
      "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
    };
  };
  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;

  # Flatpak's /etc/profile.d script never runs under the nix zsh, so add its
  # desktop entries to XDG_DATA_DIRS here (niri and the launcher see them).
  xdg.systemDirs.data = [
    "${config.home.homeDirectory}/.local/share/flatpak/exports/share"
    "/var/lib/flatpak/exports/share"
  ];
}
