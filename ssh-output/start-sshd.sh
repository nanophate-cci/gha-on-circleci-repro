#!/usr/bin/env bash
# Starts an SSH server for the current user on 127.0.0.1:2222, with a throwaway key.
set -euo pipefail
dir="$HOME/ssh-output"
mkdir -p "$dir"
chmod 700 "$dir"

if [ ! -x /usr/sbin/sshd ]; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq openssh-server
fi

rm -f "$dir"/host_key* "$dir"/user_key*
ssh-keygen -q -t ed25519 -N '' -f "$dir/host_key"
ssh-keygen -q -t ed25519 -N '' -f "$dir/user_key"
cp "$dir/user_key.pub" "$dir/authorized_keys"

cat > "$dir/sshd_config" <<CONF
Port 2222
ListenAddress 127.0.0.1
HostKey $dir/host_key
AuthorizedKeysFile $dir/authorized_keys
PidFile $dir/sshd.pid
PasswordAuthentication no
KbdInteractiveAuthentication no
UsePAM no
StrictModes no
CONF

cat > "$dir/config" <<CONF
Host target
  HostName 127.0.0.1
  Port 2222
  User $(id -un)
  IdentityFile $dir/user_key
  IdentitiesOnly yes
  UserKnownHostsFile /dev/null
  StrictHostKeyChecking no
  LogLevel ERROR
CONF

/usr/sbin/sshd -f "$dir/sshd_config" -E "$dir/sshd.log"
ssh -F "$dir/config" target true </dev/null || { cat "$dir/sshd.log"; exit 1; }
echo "SSH server is ready"
