# Comprehensive Setup of Mainframe VM for Cyber Range
This document is a work-in-progress. It is published in this state for the benefit of the developer.

## Step 1: Create VM & Install Ubuntu Server
- set interface to be on the correct bridge (vmbr1 on a default install)
- allocate 32 GiB disk space, 8192 MiB RAM, and 4 CPU cores
- deselect LVM groups during the install
- select OpenSSH during the install
- otherwise follow default values
- reboot the VM

## Step 2: Set Static IP & DNS Nameservers
Log in to the VM using the primary user. Set the VM to the IPv4 address 172.16.x.10/24 with a default gateway at 172.16.x.1. The variable x is assumed to be 0 for a default install, modified when running multiple ranges on a host server. After installing the heredoc provided below, run `sudo netplan apply`. Read the existing YAML file at `/etc/netplan/*.yaml` and maintain the exact values represented by the 4 instances of the `*` symbol in the heredoc.

### Configuration Heredoc
```
cat > /etc/netplan/*.yaml <<'EOF'
network:
  renderer: networkd
  ethernets:
    en*:
      dhcp4: false
      addresses:
        - 172.16.x.10/24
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
Use the following runlist. This updates, upgrades, installs the external packages necessary for running the services used by the VM.

### Configuration Runlist:
```
sudo apt update && upgrade -y
sudo apt install ncat nmap libcap2-bin -y
reboot
```

## Step 4: SSH Server Hardening
Replacing admin_name with the name of the admin, run the following commands while logged in as admin.

```
curl https://github.com/admin_name.keys >> ~/.ssh/authorized_keys
sudo bash -c 'curl https://github.com/admin_name.keys >> /root/.ssh/authorized_keys'
sudo bash -c 'curl https://github.com/cyber-range/raw/main/mainframe/10-ssh-hardening.conf > /etc/ssh/sshd_config.d/10-ssh-hardening.conf'
sudo sshd -t
sudo systemctl enable --now sshd
```

### SSH Hardening Validation
Review the effective sshd configuration by running `sudo sshd -T | less` and compare to the GitHub config document.

## Set 5: Create The "Hacker" Usergroup and Modified Scripts
For the commands (namely tcpdump and nmap) that must be made accessible to all users accessing the cyber range, these commands must be made available to a custom usergroup. Follow the runlist below.

### Usergroup Creation And Configuration Runlist
```
sudo mkdir /opt/bin
sudo mkdir /opt/scripts
sudo groupadd -f hacker
sudo dpkg-statoverride --update --add root hacker 750 /usr/bin/tcpdump
sudo dpkg-statoverride --update --add root hacker 750 /usr/bin/nmap
sudo curl -L -o /opt/scripts/set-hacker-permissions https://github.com/alexanderhirning/cyber-range/raw/main/mainframe/set-hacker-permissions
sudo chmod 755 /opt/scripts/set-hacker-permissions
sudo /opt/scripts/set-hacker-permissions
sudo curl -L -o /etc/apt/apt.conf.d/99-hacker-permissions https://github.com/alexanderhirning/cyber-range/raw/main/mainframe/99-hacker-permissions
sudo curl -L -o /opt/bin/* https://github.com/alexanderhirning/cyber-range/raw/main/mainframe/bin/*
sudo chmod 755 /opt/bin/*
```

Note that when adding packages (e.g. metasploit, etc.) to this list, these packages must be included in the following setup:

- sudo dpkg-statoverride --update --add root hacker 750 ${/path/to/package}
- /opt/scripts/set-hacker-permissions (follow the format of the existing lines from tcpdump and nmap - ensure the correct permissions are granted based on the exact needs of the package)

Additionally, if installing a wrapper script to /opt/bin/ is required, ensure that you run `chmod 755` with that wrapper script's absolute path.

### Validation:
Add your user to the "hacker" usergroup by running `sudo usermod -aG hacker $(whoami)` (note that `whoami` is evaluated prior to running the command, so this evaluates to the user's username and not "root"). Log out and back in, then run `tcpdump` and `nmap -A localhost` to confirm that both commands are able to be run without sudo.

## Modify Path
Modify the path of everyone everywhere, applying all command modifications previously made in /opt/bin/ to all users. Follow the runlist below.

### Path Configuration Runlist
```
sudo tee /etc/profile.d/custom-path.sh >/dev/null <<'EOF'
case ":$PATH:" in
    *:/opt/bin:*) ;;
    *) export PATH="/opt/bin:$PATH" ;;
esac
EOF
sudo tee /etc/sudoers.d/10-secure-path >/dev/null <<'EOF'
Defaults secure_path="/opt/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
EOF
sudo chmod 0440 /etc/sudoers.d/10-secure-path
sudo chown root:root /etc/sudoers.d/10-secure-path
sudo visudo -c
sudo reboot
```

## Step 7: User Setup


### Create insecure_user
Replace password123 with a unique, secure value. Do not re-use the password for insecure_user on other devices, as we do *not* want logins as insecure_user on this VM to be possible.

```
sudo useradd -m -G hacker insecure_user
sudo passwd insecure_user password123
```

## Take A Snapshot of The VM in its "clean" state
