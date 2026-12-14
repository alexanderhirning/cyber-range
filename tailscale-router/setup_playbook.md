# Setup Tailscale on Alpine for Cyber Range
- Set bridge to correct linux bridge on host (not vmmbr0)
- Grant 8 GiB disk space, 2 CPU Cores, and 2048 MiB RAM (all a very generous amount)

#### A Note on DNS Nameservers
When your cyber range is set up this way, I'm assuming that you don't want ANY traffic to touch ANY private networks outside your segmented range. I'm assuming that you're tunneling into the range through an externally accessible provider (as is the case with a free tailscale or netbird account by default). This setup is primarily intended for individuals who only have one proxmox server and want to dedicate a part of it to a cyber range while leaving the rest of it open for other services. Because of the segmentation established by this setup, any DNS nameservers that you have set on your main proxmox server (outside the range) is inaccessible (including the DNS nameserver run on the proxmox host by default). If you can ping external addresses (such as 8.8.8.8) but not external domains (such as google.com), try your VM's DNS nameservers to 1.1.1.1,8.8.8.8. You can check the nameserver by running `resolvectl status` or `cat /etc/resolv.conf`. While I do not recommend setting up LXCs on a cyber range (because they're a possible attack vector to the host's kernel), you'll have to set the DNS nameserver to something other than the system default during the LXC creation process.

## Set Up The Alpine Install
Boot the machine and log in as root. there will be no password by default on the installer ISO. **Confirm that you are able to ping google.com** (if not, see the section titled "Connecting to the Internet"). Run the `setup-alpine` command to get started and follow the prompts. I've outlined the basic order of things, but your setup may vary slightly.

1. Select `us` for keyboard layout. For a default English language keyboard, select `us` again.
2. Create a system hostname in FQDN layout. This should look something like `example.internal`. (You can use whatever name you like, but `.internal` is the only TLD in compliance with **ICANN Resolution 2024.07.29.06**, so pick something that ends in `.internal`.)
3. On the `eth0` interface, set the IPv4 address to something along the lines of `172.16.0.2/24`.
  1. Note: I've found that you actually can't set the CIDR and the IP in the same command. If this happens to you, set the IP address by itself and it'll prompt you to confirm the CIDR
  2. Make sure your gateway is set to the correct address for the bridge you're using.
  3. I'm assuming that you're using `.1` as your main router, so `.2` makes a lot of sense on a simple network like a cyber range. You can choose any subnet of `172.16.0.0/12`, In compliance with **RFC 1918**, which outlines `172.16.0.0/12` as the "20-bit block".
  4. I recommend setting the IPv6 address to `none` or `auto`.
4. Select `n` when asked about further manual network configuration.
5. Set the **DNS domain name** to `internal`.
6. set **DNS nameserver(s)** to `1.1.1.1 8.8.8.8` (note the lack of a comma, unlike most setups). If you're having resolving syntax issues, just set it to `1.1.1.1` and worry about failover after the initial setup.
7. Set a secure root password that you don't use anywhere else. Remember that you don't want anyone to successfully crack this password, but you also don't want it to be the same as your other passwords, just in case someone tries (this IS a cyber range, after all).
8. For the timezone, probably enter `US` and `Pacific`, unless you're not from the West Coast of the US. (Make sure it's set to the correct timezone for your actual location).
9. Hit enter to skip the proxy settings.
10. Select `c` (to enable community repositories) and then `f` when asked for an APK mirror or enter your preferred mirror (I'm closest to dl-cdn.alpinelinux.org). If you get an error saying you can't find the mirror, see the section below titled `connecting to the internet`.
11. Create a user that isn't root. PLEASE. You can even just set it to your name or favorite fruit or something.
  1. Put as much effort into making this password as you did for the root password.
  2. Don't make all of your passwords the same for the range. If you use the same password for everything you want to access, one of the devices will get hacked eventually and the rest of them will be compromised.
  3. TOP TIP: You can make the password super long and complicated; just add your SSH public key to the user instead of remembering the password! You can do this for root users and non-root users that you don't want other people to access throughout the range. I recommend writing the password down *somewhere* (or better, using a password manager) just in case, but you don't have to put any more effort into it than mashing random buttons on the keyboard.
12. Select `openssh` for the ssh server. Here you can add your SSH public key (NEVER your private key). Accept the default `prohibit-password`.
13. Select `sda` for the disk (probably) and type `sys` for the install type for a normal install on a normal Proxmox VM. Finally, select `y` if you understand the implication of what you're doing. (Your setup may have named the disk something else and/or you may have multiple disks. IF THERE ARE MULTIPLE DISKS SHOWN, BE 100% CERTAIN YOU HAVE THE RIGHT ONE!)
14. Reboot the VM when you're ready to continue.

### Connecting to the Internet
It is possible that you don't have internet access on your VM yet, but you will need it for the installation process (assuming you, like me, were dumb and used the default VM ISO and not the extended one). Before running `setup-alpine`, you'll need to connect to the internet.

If you've followed the rest of my proxmox range setup process, you'll note that my default gateway for the VM bridge is `172.16.0.1/24` and this VM is `172.16.0.2/24` with an interface called eth0. We need to set those values manually before we do anything else. Run the following list of commands (modifying them as needed if your setup varies from mine).

```
cat > /etc/network/interfaces <<'EOF'
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 172.16.0.2/24
    gateway 172.16.0.1
EOF
cat > /etc/resolv.conf <<'EOF'
nameserver 1.1.1.1
nameserver 8.8.8.8
EOF
rc-service networking restart
```

TOP TIP: I've typed `resolve.conf` one too many times. If you've done the same, there's a simple solution. You can quickly rename the file by running `mv /etc/resolve.conf /etc/resolv.conf`. You'll have to re-run the `rc-service networking restart` command.

### In Case You Forgot To Create A Real Non-Root User
It is possible to blindly skip past creating a default user. Not to worry, you can actually log in as root and fix this easily. Run the following list of commands, changing the relevant information to whatever you like and selecting a secure password. I'll use johndoe as my example username.

```
adduser -h /home/johndoe -s /bin/ash johndoe
```

Enter a secure, unique password.

```
addgroup johndoe wheel
apk add doas
echo 'permit persist :wheel' > /etc/doas.d/wheel.conf
chmod 0400 /etc/doas.d/wheel.conf
```

Now that you're ready, go ahead and logout with the `exit` command and login as your new user

RABBITHOLE: You can also use sudo on alpine if you prefer it over doas. However, doas is a simpler, more lightweight solution and is the default used by the setup-alpine command. You can do whatever you like, but the rest of this playbook expects doas.

## Setting Up The Tailscale Connection
Now that you've set up the alpine install and rebooted the VM, we'll set up tailscale on the VM. Login as the user you created. Then, run the following commands. The first time you run doas, you'll have to enter your password.

```
doas apk update
doas apk upgrade
doas apk add tailscale
doas apk add iptables
doas apk add openrc
doas apk add openssh
doas apk add nano
doas rc-update add sshd
doas rc-service sshd start
doas rc-update add tailscale default
doas rc-service tailscale start
doas ash -c 'echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf'
doas sysctl net.ipv4.ip_forward=1
doas tailscale up
```

At this point, copy the login address and log in to tailscale to approve the device on your tailnet.

TOP TIP: If you forgot to enable the community repositories, you can add it by editing the `/etc/apk/repositories` file. If you've never used vi before, run `doas apk add nano` and then `doas nano /etc/apk/repositories`. You should see a commented line under the main repository. Uncomment that line. If that line is missing, add a line identical to the previous one, but replace "main" at the end with "community".

If you've already opened vi, you are now stuck. To become unstuck, press the "ESCAPE" button, then ":" (colon), then "q", then "!" (exclamation mark), then press "ENTER".

## Setup SSH Properly
I'm assuming you've already added your SSH keys to both the user you created. There are a number of ways to do this. If you have not, see the section below titled "Keeping SSH Keys on GitHub.com" for instructions to set up your SSH public keys, which assumes you keep them on your github account.

We're going to use nano (or vi, if you prefer) to modify specific lines in the ssh config file to allow specific access methods for this VM. Some of these settings are to improve the service's availability, and some of these are to improve the service's privacy. If you skip this, you may lock yourself out of SSH entirely in the next step. To begin, run `doas nano /etc/ssh/sshd_config`. Then modify the following lines and remove any comments (`#`) from them (also, change johndoe to your username).

```
Port 20000

LogLevel VERBOSE

LoginGraceTime 30
PermitRootLogin no
MaxAuthTries 3
MaxSessions 3

PubkeyAuthentication yes

PasswordAuthentication no
PermitEmptyPasswords no

KbdInteractiveAuthentication no

AllowAgentForwarding no
AllowTcpForwarding no
X11Forwarding no
PermitUserEnvironment no
ClientAliveInterval 300
ClientAliveCountMax 2
MaxStartups 3:50:10
PermitTunnel no

AuthenticationMethods publickey
AllowUsers johndoe
```

RABBITHOLE: you can set up a config file in `/etc/ssh/sshd_config.d/` with a heredoc, which is a more pleasant user experience and doesn't require any nano at all.

These lines are presented in the order that they appear in the file. The final two lines must be typed by yourself. While you can use any port besides 22, I recommend using something you can remember. Close nano with `CTRL+S` and `CTRL+X`.

In a new terminal on your computer, run `ssh -p 20000 johndoe@<tailscale_ip_address>`

TOP TIP: We use a non-standard port on SSH for a number of reasons. While yes, it's technically more secure because people are less likely to scan it, we actually have a more compelling reason to leave port 22 open: we want to forward port 22 to a VM that our users can use in the range. We don't want them logging into our router VM, so we forward port 22 to another VM they can mess around on safely. We give our users priority for the standard port because we want their experience to be as smooth as possible - and we don't want to let them know there's any funny business going on on our range. However, crucially, we are the only real admin on the cyber range, and while we may give out root access on insecure VMs, that doesn't mean we're giving up any kind of control over our range as a whole. Part of that is separating VMs that have permission to act as us (like this routing VM that is connected to a personal tailscale account) from VMs that we hand out control of.

### Keeping SSH Keys on GitHub.com
If you, like me, host your various SSH keys on your github account, you can get these keys onto the machine with the following commands (replacing "yourname" with your github account name).

```
mkdir .ssh
doas apk add curl
curl https://github.com/yourname.keys >> .ssh/authorized_keys
doas mkdir /root/.ssh
doas ash -c 'curl https://github.com/yourname.keys >> /root/.ssh/authorized_keys'
```

## Set Up Routing To A Secondary VM
Rather than giving users access to this primary VM, we could set up SSH access through a TLS jump tunnel to a secondary VM (probably Ubuntu, as this is more familiar to your students). You actually provide this SSH access a wide variety of ways. I have chosen to do it in a rather unorthodox (and almost entirely invisible) way, and you get to follow along in my mild insanity if you would like. If you like routing, I challenge you to find a better, more appropriate way to do this final step of setting up the router.

```
doas rc-update add local default
doas mkdir /etc/local.d
doas ash -c 'curl -L -o /etc/local.d/network.start https://github.com/alexanderhirning/cyber-range/raw/main/tailscale-router/ip_forward.sh'
doas chmod +x /etc/local.d/network.start
```

## Further Rabbit Holes To Chase
These are ideas to point you in the direction of further research, not absolute requirements for a standard setup. Still, you may find these interesting concepts to pursue in the name of security and paranoia.

- Set up fail2ban for your SSH connection.
- Set up port knocking with *nftables* to foil scans and prevent login attempts from inside the cyber range.
- Set firewall *FORWARD* rules to only allow incoming SSH connections on the tailscale interface by dropping packets to those ports (knocking port if any and actual SSH port).
- Set a rate limit on the VM's disk I/O, in case someone tries to break your computer by overloading your VM's disk with arbitrary I/O. This is much less of a concern if you trust your friends.
- Set requirements for specific, overly strong SSH key encryption standards

I challenge anyone who finds this process interesting to create an automated script (or a series of scripts) that:

1. Automatically configures the alpine installation process for a standard Proxmox environment.
2. Pulls public SSH keys from a public source, like github.com.
3. Completes the entire setup from this playbook.
4. Would be transferrable to anyone looking to run this setup with minimal effort, interactively taking user input to get any necessary information from the installing user (such as github account name for SSH key setup).
5. Has built in error handling for likely issues and errors (misconfigured network connection, nonexistent github account, script already partially run, etc.) that points the installing user in the right direction to fix these issues.

If you do, I encourage you to publish it to your GitHub account and email me a link to your work.
