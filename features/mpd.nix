{ config, ... }:

let
  user = config.my.user;
  userCfg = config.users.users.${user};
in

{
  services.mpd = {
    enable = true;
    inherit user;
    settings = {
      audio_output = [
        {
          type = "pipewire";
          name = "PipeWire";
        }
      ];
      music_directory = "${userCfg.home}/Music";
    };

    startWhenNeeded = true;
  };

  systemd.services.mpd.environment.XDG_RUNTIME_DIR = "/run/user/${toString userCfg.uid}";
}
