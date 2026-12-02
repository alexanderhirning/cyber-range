# Cyber Range Project Array
A cleaned up, far less vibe-coded version of the lessons and demos available in my "hacknight" repo. This repo is intended to be more of a study resource than a complete, polished product or software. I will make an attempt to keep it updated with the demos as I develop them.

### Hardware and Software Requirements
This repo and the demos contained within it expect that you are running Proxmox VE on your homelab. I assume you have a free tailscale account and a basic understanding of Linux systems, in addition to an internet connection. I recommend at least 16-32 GiB of RAM and 8 logical CPU cores (aka threads) on a relatively modern CPU. That's a best guess on my part based on the expected scale of projects I haven't completed or even started yet. If you plan to run multiple of these projects at once, your mileage may vary.

### Notes on Design Choices
- I use tailscale because my network runs on tailscale, and because it is free. You may be able to replicate my work on Netbird, Wireguard, or another VPN you prefer, but it will require deviating from my setup to some degree.
- I use the Proxmox Virtual Environment because my mentors use PVE, and because it is free. I highly recommend familiarizing yourself with the Proxmox Virtual Environment if you are unfamiliar.
- I use github.com because my professors recommend github.com, and because it is free. I have also heard good things about gitlab.com, which I am less familiar with. It is possible that I will make this repo available on both services, or that I will entirely migrate the project to GitLab at some point in the future.
- I use Ubuntu VMs because my mentees are most familiar with *GNU+Linux with systemd running a Debian-13 based Ubuntu operating system*, and because Ubuntu is free.
- I use Alpine VMs because my mentees are most familiar with *GNU+Linux with systemd running a Debian-13 based Ubuntu operating system*, and because Alpine is not even GNU.
- I heavily misuse the /opt/ filesystem hierarchy standard because I like it that way.

The playbooks are straightforward enough setup guides that I am able to follow them. However, I also wrote them, so I may have access to more context than I imparted in my writings. If you're struggling to understand something I wrote, I was probably tired when I wrote it. Consider contacting me via email.

### Contact Me
You can contact Alex Hirning at alexanderhirning247@gmail.com.

### Contributing To These Projects
I highly encourage that you use my projects as a basis and jumping off point for your own iterations and projects. I encourage you to set these ranges up for your own learning benefit, and to share with your friends. I also encourage you to create your own public github repository and publish your work there.

If you'd like to contribute to this source project in particular or collaborate with me directly, have your club president reach out to the president of the *Whatcom Community College Cybersecurity Association* through the correct channels. They'll know how to reach me. This information will be out of date as of Fall, 2027.
