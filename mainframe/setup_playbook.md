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
Use the following runlist. This updates, upgrades, and installs the external packages necessary for running the services used by the VM.

### Configuration Runlist:
```
sudo apt update && upgrade -y
sudo apt install ncat nmap -y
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

## Step 5: User Setup


## Step 6: Create insecure_user on mainframe.

## Take snapshot of VM and create full backup

## TODO:
- Create auto-install config file, which I KNOW Ubuntu allows.
