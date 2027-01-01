#!/bin/bash
# Linux desktops are administered through Systems Manager only. Turn SSH off now and keep it
# off after a reboot. Ubuntu calls the service ssh, and Amazon Linux calls it sshd. The socket
# unit can listen on port 22 by itself, so it is included. A missing unit is not an error.
set -u
for unit in ssh.socket ssh.service sshd.socket sshd.service; do
  systemctl disable --now "$unit" || true
  systemctl mask "$unit" || true
done
