# Comprehensive Setup of Target VM for Cyber Range
This document is a work-in-progress. It is published in this state for the benefit of the developer.

## Step 1: Create VM & Install Ubuntu Server
- set interface to be on the correct bridge (vmbr1 on a default install)
- allocate 16 GiB disk space, 4096 MiB RAM, and 4 CPU cores
- deselect "Set up this disk as an LVM group" during the install
- create a sudoer user profile based on the format:
  - name: Insecure User
  - server name: target#
  - username: insecure_user
  - password: refer to password creation policy for intentionally insecure VMs.
- select "Install OpenSSH server" during the install.

Otherwise, follow default values. Reboot the VM through the install menu.

## Step 2: Set Static IP and DNS Nameservers
Log in to the VM using the primary user. Set the VM to the IPv4 address 172.16.x.20/24 with a default gateway at 172.16.x.1. The variable x is assumed to be 0 for a default install, modified when running multiple ranges on a host server. After installing the heredoc provided below, run `sudo netplan apply`. Read the existing YAML file at `/etc/netplan/*.yaml` and maintain the exact values represented by the 4 instances of the `*` symbol in the heredoc.

### Configuration Heredoc
```
cat > /etc/netplan/*.yaml <<'EOF'
network:
  renderer: networkd
  ethernets:
    en*:
      dhcp4: false
      addresses:
        - 172.16.x.20/24
      routes:
        - to: default
          via: 172.16.x.1
      nameservers:
        addresses: [1.1.1.1, 8.8.8.8]
      match:
        macaddress: *
      set-name: en*
  version: 2
EOF
```

## Step 3: APT Package Installation
Use the following runlist. This updates, upgrades, and installs the external packages necessary for running the services (including vulnerable services) used by the VM. When prompted during the postfix install, select "Internet Site" and set the FQDN to "target.internal".

### Configuration Runlist
```
sudo apt update && upgrade -y
sudo apt install ssh ncat nmap inetutils-telnetd python3-pyinotify python3-psutils auditd vsftpd postfix -y
sudo update-inetd --enable telnet
sudo systemctl daemon-reload
sudo systemctl restart inetd
sudo systemctl enable --now vsftpd
sudo systemctl enable --now postfix
reboot
```

## Step 4: SSH Server Setup
Replacing admin_name with the name of the admin, run the following commands while logged in as admin. There is no real hardening on this server because it is the target server, so it is left intentionally insecure.

```
curl https://github.com/admin_name.keys >> ~/.ssh/authorized_keys
sudo bash -c 'curl https://github.com/admin_name.keys >> /root/.ssh/authorized_keys'
sudo systemctl enable --now sshd
```

## Step 5: Shadow Bash Commands
Modify the custom path for all users to include `/opt/bin`, which will be used to override normal bash commands that would disable or shutdown the range's target VM.

## Step 6: Set File Tripwires and User Connection Monitoring
Install and enable kernel-level tripwires on specific files, to check when certain operations are completed by certain users. Additionally, install session-based connection monitoring to log when users connect through the mainframe (requires refactor of existing monitoring code).
