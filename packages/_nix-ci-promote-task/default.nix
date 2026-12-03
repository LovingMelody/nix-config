# fast-forwards palette-town after a green sylph-co build, see nix-ci.nix
{
  writeShellApplication,
  cacert,
  curl,
  git,
  jaq,
  openssh,
  coreutils,
}:
writeShellApplication {
  name = "_nix-ci-promote-task";
  runtimeInputs = [coreutils curl git jaq openssh];
  text = ''
    export SSL_CERT_FILE=${cacert}/etc/ssl/certs/ca-bundle.crt
    export GIT_SSH_COMMAND="ssh -i $PROMOTE_SSH_KEY -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"
    # unmerged PRs can have green builds too
    status=$(curl -fsS --retry 3 "https://api.github.com/repos/LovingMelody/nix-config/compare/sylph-co...$NIX_CI_GIT_COMMIT_SHA" | jaq -r .status)
    if [ "$status" != identical ] && [ "$status" != behind ]; then
      echo "Not on sylph-co ($status), skipping"
      exit 0
    fi
    repo=$(mktemp -d)
    trap 'rm -rf "$repo"' EXIT
    # nix-ci checkouts are shallow
    git clone --bare --filter=blob:none git@github.com:LovingMelody/nix-config.git "$repo"
    cd "$repo"
    # don't rely on just the api
    if ! git merge-base --is-ancestor "$NIX_CI_GIT_COMMIT_SHA" sylph-co; then
      echo "Not on sylph-co, skipping"
      exit 0
    fi
    # a newer build may have been promoted first
    if ! git merge-base --is-ancestor "$NIX_CI_GIT_COMMIT_SHA" palette-town; then
      git push origin "$NIX_CI_GIT_COMMIT_SHA:refs/heads/palette-town"
    fi
  '';
}
