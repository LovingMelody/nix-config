# fast-forwards palette-town after a green sylph-co build, see nix-ci.nix
{
  writeShellApplication,
  git,
  openssh,
}:
writeShellApplication {
  name = "_nix-ci-promote-task";
  runtimeInputs = [git openssh];
  text = ''
    export GIT_SSH_COMMAND="ssh -i $PROMOTE_SSH_KEY -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"
    repo=$(mktemp -d)
    trap 'rm -rf "$repo"' EXIT
    # nix-ci checkouts are shallow
    git clone --bare --filter=blob:none git@github.com:LovingMelody/nix-config.git "$repo"
    cd "$repo"
    # a newer build may have been promoted first
    if ! git merge-base --is-ancestor "$NIX_CI_GIT_COMMIT_SHA" palette-town; then
      git push origin "$NIX_CI_GIT_COMMIT_SHA:refs/heads/palette-town"
    fi
  '';
}
