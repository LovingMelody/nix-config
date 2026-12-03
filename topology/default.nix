# Topology config
{
  config,
  pkgs,
  ...
}: let
  inherit (config.lib.topology) mkConnection mkInternet mkRouter;
in {
  networks.home = {
    name = "Home Network";
    cidrv4 = "10.0.0.0/24";
  };
  icons.interfaces.tailscale.file = pkgs.fetchurl {
    url = "https://simpleicons.org/icons/tailscale.svg";
    hash = "sha256-uJp7MZqxjS8NiSRSOS6SxAWHfJD57xaMaIZT+bXF01c=";
    # Black is unreadable on the map & the title gets rendered as text
    postFetch = ''
      sed -i -e "s|<title>.*</title>||" -e "s|<svg |<svg fill=\"#fff\" |" "$out"
    '';
  };
  networks.tailScale.icon = "interfaces.tailscale";
  nodes.internet = mkInternet {
    connections = mkConnection "router" "wan";
  };
  nodes.router = mkRouter "GL-BE9300" {
    info = "GL.iNet GL-BE9300";
    interfaceGroups = [["wan"] ["lan" "wifi"]];
    connections = {
      lan = [
        (mkConnection "Snow" "enp7s0")
        (mkConnection "Rotom" "enp7s0")
        (mkConnection "home-assistant" "eth0")
      ];
      wifi = [
        (mkConnection "Snow" "wlp7s0f0")
        (mkConnection "Rotom" "wlan0")
        (mkConnection "Vulpix" "wlp2s0")
      ];
    };
    interfaces.tailscale0 = {
      network = "tailScale";
      virtual = true;
      type = "tailscale";
    };
  };
  nodes.home-assistant = {
    deviceType = "device";
    hardware.info = "Home Assistant Yellow";
    interfaces.eth0.network = "home";
    interfaces.tailScale.network = "tailScale";
    services.NUT = {
      name = "Network UPS Tools";
      icon = "${pkgs.nut}/html/nut-logo-60x60.png";
    };
    services.HA = {
      name = "Home Assistant";
      icon = "services.home-assistant";
    };
  };
}
