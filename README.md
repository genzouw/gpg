# gpg

[![Docker Cloud build status](https://img.shields.io/docker/cloud/build/genzouw/gpg?style=for-the-badge)](https://hub.docker.com/r/genzouw/gpg/)
[![Docker Pulls](https://img.shields.io/docker/pulls/genzouw/gpg.svg?style=for-the-badge)](https://hub.docker.com/r/genzouw/gpg/)
[![Docker Cloud Automated build](https://img.shields.io/docker/cloud/automated/genzouw/gpg.svg?style=for-the-badge)](https://hub.docker.com/r/genzouw/gpg/)

[![dockeri.co](https://dockeri.co/image/genzouw/gpg)](https://hub.docker.com/r/genzouw/gpg)

## Description

Docker image that give `gpg` command.

*Please contact me anytime if you have a problem or request! My information is posted at the bottom of this document.*

## Requirements

* [Docker](https://www.docker.com/)

## Installation

**You do not need to install !**

## Usage

Keys are stored in `$HOME/.gnupg-docker` on the host, separately from your working files (mounted from the current directory).

```bash
# Create the keyring directory first. If it does not exist, Docker on Linux creates it as root.
mkdir -p -m 700 "$HOME/.gnupg-docker"

# It is convenient to create aliases.
# gpg     : for commands that do not prompt (standard input can be piped)
# gpg-tty : for commands that prompt for input, such as a passphrase or a confirmation
alias gpg='docker run -i --rm -u "$(id -u):$(id -g)" --tmpfs "/run/user/$(id -u):uid=$(id -u),gid=$(id -g),mode=700" -v "$PWD:/workdir" -v "$HOME/.gnupg-docker:/gnupg" -e GNUPGHOME=/gnupg genzouw/gpg'
alias gpg-tty='docker run -it --rm -u "$(id -u):$(id -g)" --tmpfs "/run/user/$(id -u):uid=$(id -u),gid=$(id -g),mode=700" -v "$PWD:/workdir" -v "$HOME/.gnupg-docker:/gnupg" -e GNUPGHOME=/gnupg genzouw/gpg'

# Generate public and private keys
gpg-tty --gen-key

# Public key output
gpg --armor --output my.key.pub --export genzouw

# Public key acquisition (for customers)
gpg --import my.key.pub

# Public key acquisition from a keyserver (there is no default keyserver, so specify one)
gpg --keyserver hkps://keyserver.ubuntu.com --recv-keys <KEY_ID>

# Encryption (for customers). gpg asks for confirmation if the imported key is not trusted yet.
echo 'My name is Genzo' > text.txt
gpg-tty --encrypt --recipient 'genzouw' text.txt

# Decryption
gpg-tty -o text.txt --decrypt text.txt.gpg

# Encryption of standard input (with a key you generated yourself)
echo 'My name is Genzo' | gpg --armor --encrypt --recipient 'genzouw'
```

> **Note:** The container runs as a non-root user. `-u "$(id -u):$(id -g)"` makes the files it creates owned by your host user. `--tmpfs` keeps the `gpg-agent` sockets out of the mounted directory, where Docker Desktop for Mac may fail to reuse them.

### Migrating from `$PWD/.gnupg`

Earlier versions of this README stored keys in `.gnupg` under the current directory. To move them, run the following in each directory that has one.

The migration runs in a single container. With the `keyboxd` keyring format (`.gnupg/public-keys.d/pubring.db`), a container that exits can leave a lock file behind, and the next container stops at `waiting for lock`. Make sure no `gpg` container is using the directory before you start.

```bash
# Only if the files were created by an older root-based image
sudo chown -R "$(id -u):$(id -g)" "$PWD/.gnupg"

# Remove a lock file left by a finished container
rm -f "$PWD/.gnupg/public-keys.d/pubring.db.lock"

# Public keys, trust settings, private keys and revocation certificates. Enter the passphrase when asked.
docker run -it --rm -u "$(id -u):$(id -g)" --tmpfs "/run/user/$(id -u):uid=$(id -u),gid=$(id -g),mode=700" -v "$PWD:/workdir" -v "$HOME/.gnupg-docker:/gnupg" -e GNUPGHOME=/gnupg --entrypoint sh genzouw/gpg -c '
  set -e -o pipefail
  export GPG_TTY="$(tty)"
  # Point GNUPGHOME at the old keyring. With only --homedir, GnuPG 2.2 cannot connect to gpg-agent.
  old_gpg() { GNUPGHOME=/workdir/.gnupg gpg "$@"; }
  # backup and restore keep data that a plain export drops, such as local signatures (--lsign-key)
  old_gpg --export-options backup --export | gpg --import-options restore --import
  old_gpg --export-ownertrust | gpg --import-ownertrust
  # Fingerprints of keys and subkeys whose secret part is available (field 15 is "#" if it is missing)
  has_secret="/^(sec|ssb):/ {ok = (\$15 != \"#\")} /^fpr:/ && ok {print \$10}"
  fprs=$(old_gpg --with-colons --list-secret-keys | awk -F: "$has_secret")
  if [ -n "$fprs" ]; then
    # Export to a file on the tmpfs first, so that passphrase prompts of export and import never overlap
    secret="/run/user/$(id -u)/secret.gpg"
    old_gpg --output "$secret" --export-secret-keys
    gpg --import "$secret"
    rm -f "$secret"
  fi

  mkdir -p -m 700 /gnupg/openpgp-revocs.d
  for f in /workdir/.gnupg/openpgp-revocs.d/*.rev; do
    if [ -e "$f" ]; then cp -p "$f" /gnupg/openpgp-revocs.d/; fi
  done

  # Check that every secret key in the old keyring is also in the new one
  new_fprs=$(gpg --with-colons --list-secret-keys | awk -F: "$has_secret")
  for fpr in $fprs; do
    echo "$new_fprs" | grep -qxF "$fpr" || { echo "Secret key not migrated: $fpr" >&2; exit 1; }
  done
  echo "Migration completed."
'
```

Configuration files such as `gpg.conf` are not copied. If you have any in `$PWD/.gnupg`, copy them to `$HOME/.gnupg-docker`. Delete the old `$PWD/.gnupg` only after the command above prints `Migration completed.`

## Relase Note

|date      |version|note          |
|---       |---    |---           |
|2020-05-14|0.1    |first release.|

## License

This software is released under the MIT License, see LICENSE.

## Help

Got a question ?

File a [Github issue](https://github.com/genzouw/gpg/issues), send an email to [genzouw@gmail.com](mailto:genzouw@gmail.com) or tweet to [@genzouw](https://twitter.com/genzouw) on Twitter.

## Author Information

[genzouw](https://genzouw.com)

* Twitter   : @genzouw ( https://twitter.com/genzouw )
* Facebook  : genzouw ( https://www.facebook.com/genzouw )
* LinkedIn  : genzouw ( https://www.linkedin.com/in/genzouw/ )
* Gmail     : genzouw@gmail.com
