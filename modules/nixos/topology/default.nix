_: {
  options.TM.topology = {};

  config = {
    topology.networks.home = {
      name = "Home Network";
      cidrv4 = "10.0.0.0/24";
    };
  };
}
