{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.TM.server.services.minecraft;
  inherit
    (lib)
    escapeShellArgs
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (lib.TM) get-secret-file;
in {
  options.TM.server.services.minecraft.backup = {
    enable = mkEnableOption "restic backups of the server to B2, every 4 hours";
    everything = mkEnableOption "backing up the whole server directory instead of only the worlds" // {default = true;};
    pruneOpts = mkOption {
      # Restrict retention flags to preserve the host and tag filters.
      type = types.listOf (types.strMatching "--keep-(last|hourly|daily|weekly|monthly|yearly)=[1-9][0-9]*");
      default = [];
      example = [
        "--keep-last=12"
        "--keep-daily=7"
        "--keep-weekly=4"
        "--keep-monthly=6"
      ];
      description = ''
        Retention policy: `restic forget` keep flags, applied after every
        successful backup of a running server and followed by `restic prune`.
        Only this host's snapshots carrying this job's tag are considered, so
        snapshots made before the tag existed are never removed.

        Empty (the default) never removes a snapshot. This deletes backups, so
        try a policy first with `restic forget --dry-run`.
      '';
    };
  };

  config = let
    # nix-minecraft keeps each server in <services.minecraft-servers.dataDir>/<name>,
    # not in cfg.dataDir, so back up from where the server actually lives
    serverDir = "${config.services.minecraft-servers.dataDir}/melody";
    serverLog = "${serverDir}/logs/latest.log";
    overworld = "${serverDir}/${cfg.worldName}";
    nether = "${serverDir}/${cfg.worldName}_nether";
    end = "${serverDir}/${cfg.worldName}_the_end";
    # nix-minecraft creates per server units / stdin
    # minecraft-server-$NAME.{service/socket}

    serverService = "minecraft-server-melody.service";
    serverSocket = "minecraft-server-melody.socket";
    stdinFifo = config.services.minecraft-servers.managementSystem.systemd-socket.stdinSocket.path "melody";
    backupTag = "minecraft-melody";
    # Only verified snapshots count toward retention.
    unverifiedTag = "${backupTag}-unverified";
    suspectTag = "${backupTag}-suspect";
    pruneFunction =
      if cfg.backup.pruneOpts == []
      then ''

        function prune {
          echo "backup.pruneOpts is empty, keeping every snapshot"
        }
      ''
      else ''

        function prune {
          restic_repo forget --host "$host" --tag ${backupTag} ${escapeShellArgs cfg.backup.pruneOpts} || return 1
          restic_repo prune
        }
      '';
  in
    mkIf (cfg.enable && cfg.backup.enable) {
      sops.secrets = {
        "Minecraft/backup/b2/applicationKey" = {
          sopsFile = get-secret-file "Minecraft/generic.yaml";
          owner = config.users.users.minecraft.name;
          reloadUnits = ["minecraft-backup.service"];
        };
        "Minecraft/backup/b2/keyID" = {
          sopsFile = get-secret-file "Minecraft/generic.yaml";
          owner = config.users.users.minecraft.name;
          reloadUnits = ["minecraft-backup.service"];
        };
        "Minecraft/backup/restic/password" = {
          sopsFile = get-secret-file "Minecraft/generic.yaml";
          owner = config.users.users.minecraft.name;
          reloadUnits = ["minecraft-backup.service"];
        };
        "Minecraft/backup/restic/repository" = {
          sopsFile = get-secret-file "Minecraft/generic.yaml";
          owner = config.users.users.minecraft.name;
          reloadUnits = ["minecraft-backup.service"];
        };
      };

      systemd = {
        timers.minecraft-backup = {
          wantedBy = ["timers.target"];
          timerConfig = {
            OnBootSec = "30min";
            OnUnitActiveSec = "4h";
          };
        };
        services.minecraft-backup = {
          inherit (cfg.backup) enable;
          # Triggered by the timer only; never pull the server up (autoStart may be off)
          after = [
            serverService
            serverSocket
          ];
          path = [
            pkgs.bash
            pkgs.gnugrep
            pkgs.jaq
            pkgs.restic
            pkgs.systemd
            pkgs.uutils-coreutils-noprefix
          ];
          serviceConfig = {
            Type = "oneshot";
            User = config.users.users.minecraft.name;
          };
          script =
            ''
              # Detect restarts even when ActiveState returns to its original value.
              function lifecycle {
                systemctl show --property=ActiveState,InvocationID,NRestarts,StateChangeTimestampMonotonic ${serverService}
              }

              function read_state {
                before=$(lifecycle)
                state=""
                while IFS='=' read -r key value; do
                  if [ "$key" = ActiveState ]; then
                    state=$value
                  fi
                done <<<"$before"
                case "$state" in
                  active | inactive | failed) ;;
                  "")
                    echo "Could not read the state of ${serverService} from systemd" >&2
                    exit 1
                    ;;
                  *)
                    echo "${serverService} is $state, skipping backup"
                    exit 0
                    ;;
                esac
              }
              read_state

              function test_readable {
                if [[ ! -r "$1" ]]; then
                  echo "File $1 is not readable"
                  exit 1
                fi
              }
              # Test if all secrets are readable
              test_readable ${config.sops.secrets."Minecraft/backup/restic/password".path}
              test_readable ${config.sops.secrets."Minecraft/backup/restic/repository".path}
              test_readable ${config.sops.secrets."Minecraft/backup/b2/keyID".path}
              test_readable ${config.sops.secrets."Minecraft/backup/b2/applicationKey".path}

              # Creating a regular file here would block socket activation.
              function rcon {
                if ! printf '%s\n' "$1" | timeout 10 dd of='${stdinFifo}' conv=nocreat,notrunc status=none; then
                  echo "Could not write to the server console (has the server stopped?)" >&2
                  return 1
                fi
              }

              function restic_repo {
                B2_ACCOUNT_ID=$(cat ${config.sops.secrets."Minecraft/backup/b2/keyID".path}) \
                B2_ACCOUNT_KEY=$(cat ${config.sops.secrets."Minecraft/backup/b2/applicationKey".path}) \
                restic \
                  --password-file ${config.sops.secrets."Minecraft/backup/restic/password".path} \
                  --repository-file ${config.sops.secrets."Minecraft/backup/restic/repository".path} \
                  "$@"
              }

              host=$(< /proc/sys/kernel/hostname)

              function backup {
                local snapshots parent flags=()
                if [ "$state" != active ]; then
                  snapshots=$(restic_repo snapshots --json --host "$host" --path "$1" --tag ${backupTag} --latest 1)
                  parent=$(jaq -r '.[0].id // empty' <<<"$snapshots")
                  if [ -n "$parent" ]; then
                    flags=(--parent "$parent" --skip-if-unchanged)
                  fi
                fi
                restic_repo backup --tag ${unverifiedTag} "''${flags[@]}" "$1"
              }

              function mark_leftovers_suspect {
                restic_repo tag --host "$host" --tag ${unverifiedTag} --remove ${unverifiedTag} --add ${suspectTag}
              }

              function mark_verified {
                restic_repo tag --host "$host" --tag ${unverifiedTag} --remove ${unverifiedTag} --add ${backupTag}
              }
            ''
            + pruneFunction
            + (
              if cfg.backup.everything
              then ''

                function do_backup {
                  backup ${serverDir}
                }

              ''
              else ''

                function do_backup {
                  if [ ! -d ${overworld} ] && [ ! -d ${nether} ] && [ ! -d ${end} ]; then
                    echo "None of the world directories exist under ${serverDir}, nothing to back up" >&2
                    return 1
                  fi

                  # Check if world folder exists run backup if it does warn if it doesnt
                  if [ ! -d ${overworld} ]; then
                  echo World folder does not exist
                  else
                    backup ${overworld}
                  fi

                  # Backup world_nether folder
                  if [ ! -d ${nether} ]; then
                    echo World nether folder does not exist
                  else
                    backup ${nether}
                  fi

                  # Backup world_the_end folder
                  if [ ! -d ${end} ]; then
                    echo "World the end folder does not exist"
                  else
                    backup ${end}
                  fi
                }

              ''
            )
            + ''

              # Tagging requires an exclusive lock. Clear stale locks after a crash.
              restic_repo unlock
              mark_leftovers_suspect

              read_state

              if [ "$state" != active ]; then
                do_backup

                if [ "$(lifecycle)" != "$before" ]; then
                  echo "${serverService} was started during the upload; a snapshot just made may be inconsistent and stays unverified" >&2
                  exit 1
                fi
                mark_verified
                exit 0
              fi

              rcon 'say §c§lWARNING: §r§cWorld backup in 10 minutes'
              sleep 5m
              rcon 'say §c§lWARNING: §r§cWorld backup in 5 minutes'
              sleep 4m
              rcon 'say §c§lWARNING: §r§cWorld backup in 1 minute'
              sleep 1m
              rcon 'say §c§lWARNING: §r§cWorld backup starting NOW!'

              saving_off=0
              function finish {
                status=$?
                if [ "$saving_off" -eq 1 ]; then
                  rcon 'save-on' || true
                fi
                if [ "$status" -ne 0 ]; then
                  rcon 'say §c§lERROR: §r§cWorld backup failed' || true
                fi
              }
              trap finish EXIT
              # Bash can enter the EXIT trap with status 0 on SIGTERM.
              trap 'exit 143' HUP INT TERM

              read_state
              if [ "$state" != active ]; then
                echo "${serverService} stopped during the warnings, leaving the backup to the next run" >&2
                exit 1
              fi

              # Arm cleanup before save-off to cover interruptions.
              saving_off=1
              rcon 'save-off'

              # rcon is fire-and-forget (stdin fifo), so wait for the server to
              # log that the flush finished before reading the world files
              log_offset=$(stat -c %s '${serverLog}' 2>/dev/null || echo 0)
              exec {save_log}< <(exec timeout 5m tail -c "+$((log_offset + 1))" -F '${serverLog}' 2>/dev/null)
              tail_pid=$!
              rcon 'save-all flush'
              saved=0
              grep -q -m1 'Saved the game' <&"$save_log" && saved=1
              kill "$tail_pid" 2>/dev/null || true
              exec {save_log}<&-
              if [ "$saved" -ne 1 ]; then
                echo "Timed out waiting for 'save-all flush' to finish" >&2
                exit 1
              fi

              do_backup

              # A restart resets save-off and invalidates the snapshot.
              if [ "$(lifecycle)" != "$before" ]; then
                echo "${serverService} restarted or changed state during the backup; the snapshot may be inconsistent and stays unverified" >&2
                exit 1
              fi

              rcon 'save-on'
              saving_off=0
              mark_verified
              trap - EXIT
              rcon 'say §a§lSUCCESS: §r§aWorld backup complete!' || true

              if ! prune; then
                rcon 'say §e§lWARNING: §r§eWorld backup saved, but removing old backups failed'
                exit 1
              fi
            '';
        };
      };
    };
}
