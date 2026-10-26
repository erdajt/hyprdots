# Realtek RTL8125D Ethernet

This PC's onboard RTL8125D (`10ec:8125`, revision `0c`) establishes a link with
`r8169` but receives no packets and cannot obtain a DHCP lease. Switching to
`r8125-dkms` restores connectivity. The configuration here selects `r8125` on
subsequent boots.

Install `r8125-dkms` and the headers for each installed kernel before applying
this configuration. Check `dkms status` for a successful r8125 build for each
kernel. This setup uses `linux-headers` and `linux-lts-headers`.

From the repository root, install the configuration and rebuild the boot images:

```bash
sudo install -Dm644 network/modprobe.d/rtl8125.conf /etc/modprobe.d/rtl8125.conf
sudo install -Dm644 network/modules-load.d/rtl8125.conf /etc/modules-load.d/rtl8125.conf
sudo mkinitcpio -P
```

The `modconf` hook in `/etc/mkinitcpio.conf` includes the blacklist in the rebuilt
initramfs. Rebuilding also updates this PC's unified kernel images. Keep the
kernel headers installed so DKMS rebuilds the driver during kernel updates.

To switch the currently running adapter without rebooting:

```bash
sudo modprobe -r r8169 r8125 && sudo modprobe r8125
sudo nmcli --wait 45 device connect enp5s0
```

Verify after switching and after the next reboot:

```bash
ethtool -i enp5s0
nmcli -f GENERAL.STATE,IP4.ADDRESS,IP4.GATEWAY device show enp5s0
ping -I enp5s0 -c 3 192.168.0.1
```

The driver should be `r8125`, NetworkManager should report `connected`, and the
interface should have an address and gateway. The ping checks the local router
using Ethernet even when Wi-Fi is connected.

To remove this driver preference:

```bash
sudo rm /etc/modprobe.d/rtl8125.conf /etc/modules-load.d/rtl8125.conf
sudo mkinitcpio -P
```

The blacklist applies to all `r8169` adapters, so this configuration is specific
to this PC. See [ArchWiki's r8125 guidance](https://wiki.archlinux.org/title/Wake-on-LAN#r8125).
