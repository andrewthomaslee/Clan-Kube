{
  lib,
  config,
  ...
}: let
  facterPath = ./../../machines + "/${config.networking.hostName}/facter.json";
  facter =
    if builtins.pathExists facterPath
    then builtins.fromJSON (builtins.readFile facterPath)
    else {};
  mainDisk = let
    disks = facter.hardware.disk or [];
    disk =
      if disks != []
      then builtins.head disks
      else {};
    names = disk.unix_device_names or [];
  in
    if names != []
    then builtins.head names
    else "/dev/sda";
in {
  boot.loader.grub.efiSupport = true;
  boot.loader.grub.efiInstallAsRemovable = true;
  boot.loader.grub.enable = true;
  disko.devices = {
    disk = {
      main = {
        name = "main";
        device = lib.mkDefault mainDisk;
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            "boot" = {
              size = "1M";
              type = "EF02";
              priority = 1;
            };
            ESP = {
              type = "EF00";
              size = "5G";
              priority = 2;
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = ["umask=0077" "noatime"];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
                mountOptions = ["noatime"];
              };
            };
          };
        };
      };
    };
  };
}
