{
  enable = true;
  dependency-discovery = {
    enable = true;
    synchronous = true;
  };
  # Discovery only sees that a job uses another job's output. These two both build KDE Frameworks 5,
  # so let breeze go first.
  dependencies."packages.x86_64-linux._nix-ci-kio-extras-kf5" = ["packages.x86_64-linux._nix-ci-breeze"];
  fail-fast = false;
  timeout = 4 * 60 * 60;
  deploy.promote = {
    enable = true;
    package = "packages.x86_64-linux._nix-ci-promote-task";
    in-repo = true;
    branches = {
      run-on = "sylph-co";
      do-not-run-on = ":pull-requests";
    };
    ssh-keys = [
      {
        public-key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICaw6Ttc0PZSbnvW5GiRLYQeDCYOKu8Yo0gYaiQVQfT5 nix-ci-promote";
        secret = "PROMOTE_SSH_KEY";
      }
    ];
  };
}
