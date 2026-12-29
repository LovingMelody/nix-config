{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.TM.services.s3ql;
  inherit
    (lib)
    genAttrs
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (config.sops) placeholder secrets templates;
  # Unencrypted cache may contain pending uploads.
  cacheDir = "/var/lib/s3ql";
  mountPoint = lib.escapeShellArg cfg.mountPoint;
in {
  options.TM.services.s3ql = {
    enable = mkEnableOption "the shared S3QL filesystem, only mounted by `systemctl start s3ql`. Needs secrets/s3ql.yaml";
    mountPoint = mkOption {
      type = types.str;
      default = "/mnt/s3ql";
      description = "Directory to mount the filesystem on";
    };
    cacheSize = mkOption {
      type = types.ints.positive;
      default = 20;
      description = "Disk space in GiB for the local copy of recently used files, emptied on unmount. The file index comes on top";
    };
  };

  config = mkIf cfg.enable {
    sops.secrets = genAttrs ["S3QL/storageUrl" "S3QL/keyID" "S3QL/applicationKey" "S3QL/passphrase"] (_: {
      sopsFile = lib.TM.get-secret-file "s3ql.yaml";
    });
    sops.templates."s3ql-authinfo" = {
      path = "/root/.s3ql/authinfo2";
      content = ''
        [s3ql]
        storage-url: ${placeholder."S3QL/storageUrl"}
        backend-login: ${placeholder."S3QL/keyID"}
        backend-password: ${placeholder."S3QL/applicationKey"}
        fs-passphrase: ${placeholder."S3QL/passphrase"}
        cachedir: ${cacheDir}
      '';
    };

    environment.systemPackages = [pkgs.s3ql];

    systemd.services.s3ql = {
      description = "Shared S3QL filesystem";
      # Manual start only. Concurrent mounts can corrupt the filesystem.
      wants = ["network-online.target"];
      after = ["network.target" "network-online.target" "nss-lookup.target"];
      before = ["systemd-user-sessions.service"];
      restartIfChanged = false;
      path = [
        pkgs.s3ql
        pkgs.util-linux
      ];

      preStart = ''
        # A crashed mount.s3ql leaves a dead mountpoint behind
        if ! stat ${mountPoint} >/dev/null 2>&1; then
          umount -l ${mountPoint} 2>/dev/null || true
        fi
        mkdir -p ${mountPoint}

        # Never force recovery while another host may be mounted.
        status=0
        fsck.s3ql --batch --log none --authfile ${templates."s3ql-authinfo".path} \
          "$(cat ${secrets."S3QL/storageUrl".path})" || status=$?
        # 128: found errors and fixed all of them
        if [ "$status" -ne 0 ] && [ "$status" -ne 128 ]; then
          exit "$status"
        fi
      '';
      script = ''
        exec mount.s3ql --systemd --log none --allow-other \
          --authfile ${templates."s3ql-authinfo".path} \
          --cachesize ${toString (cfg.cacheSize * 1024 * 1024)} \
          "$(cat ${secrets."S3QL/storageUrl".path})" ${mountPoint}
      '';

      # A private mount namespace would hide the filesystem from users.
      serviceConfig = {
        Type = "notify";
        StateDirectory = baseNameOf cacheDir;
        StateDirectoryMode = "0700";
        # SIGINT unmounts cleanly, SIGTERM quits without uploading
        KillSignal = "SIGINT";
        TimeoutStartSec = "infinity";
        TimeoutStopSec = "infinity";
      };
    };
  };
}
