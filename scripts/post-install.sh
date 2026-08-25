#!/bin/bash
# Pienzo OS - Post-install script (run in chroot after package install)

set -euo pipefail

ROOTFS="${1:-/}"
echo "[post-install] Configuring system in $ROOTFS..."

# 1. Hostname
echo "pienzo" > "$ROOTFS/etc/hostname"

# 2. Hosts
cat > "$ROOTFS/etc/hosts" << 'HOSTS_EOF'
127.0.0.1   localhost
::1         localhost
127.0.1.1   pienzo.localdomain pienzo
HOSTS_EOF

# 3. Locale
echo "LANG=en_US.UTF-8" > "$ROOTFS/etc/locale.conf"
sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' "$ROOTFS/etc/locale.gen"
chroot "$ROOTFS" locale-gen

# 4. Timezone
ln -sf /usr/share/zoneinfo/Europe/Rome "$ROOTFS/etc/localtime"

# 5. Keymap
echo "KEYMAP=it" > "$ROOTFS/etc/vconsole.conf"

# 6. Sudo/doas for user pienzo
echo "%wheel ALL=(ALL:ALL) ALL" > "$ROOTFS/etc/sudoers.d/wheel"
chmod 440 "$ROOTFS/etc/sudoers.d/wheel"
echo "permit persist :wheel" > "$ROOTFS/etc/doas.conf"

# 7. Enable systemd services (Ubuntu uses systemd)
SERVICES=(
    dbus
    NetworkManager
    bluetooth
    polkit
    acpid
    cron
    systemd-resolved
    systemd-timesyncd
)
for svc in "${SERVICES[@]}"; do
    chroot "$ROOTFS" systemctl enable "$svc" 2>/dev/null || true
done

# Disable systemd services we don't want
DISABLED=(
    systemd-networkd
    systemd-networkd-wait-online
)
for svc in "${DISABLED[@]}"; do
    chroot "$ROOTFS" systemctl disable "$svc" 2>/dev/null || true
done

# 8. Kernel modules
cat > "$ROOTFS/etc/modules-load.d/pienzo.conf" << 'MODULES_EOF'
i915
iwlwifi
btusb
snd_hda_intel
nvme
MODULES_EOF

# 9. NetworkManager config
mkdir -p "$ROOTFS/etc/NetworkManager/conf.d"
cat > "$ROOTFS/etc/NetworkManager/conf.d/20-pienzo.conf" << 'NM_EOF'
[main]
dhcp=dhcpcd
dns=systemd-resolved
rc-manager=unmanaged

[device]
wifi.scan-rand-mac-address=yes

[connection]
wifi.cloned-mac-address=random
ethernet.cloned-mac-address=random
NM_EOF

# 10. GRUB config
cat > "$ROOTFS/etc/default/grub" << 'GRUB_EOF'
GRUB_DEFAULT=0
GRUB_TIMEOUT=3
GRUB_TIMEOUT_STYLE=hidden
GRUB_DISTRIBUTOR="Pienzo OS"
GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=0 rd.udev.loglevel=0 vt.global_cursor_default=0 plymouth.enable=1 splash"
GRUB_CMDLINE_LINUX=""
GRUB_TERMINAL_OUTPUT="gfxterm"
GRUB_GFXMODE=1920x1080x32
GRUB_GFXPAYLOAD_LINUX=keep
GRUB_BACKGROUND="/boot/grub/pienzo-grub.png"
GRUB_EOF

# 11. Plymouth theme
mkdir -p "$ROOTFS/usr/share/plymouth/themes/pienzo"
# Assets will be copied from skel

# 12. Auto-login for user pienzo (getty override)
mkdir -p "$ROOTFS/etc/systemd/system/getty@tty1.service.d"
cat > "$ROOTFS/etc/systemd/system/getty@tty1.service.d/autologin.conf" << 'AUTOLOGIN_EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin pienzo --noclear %I $TERM
AUTOLOGIN_EOF

# 13. Copy user skel configs
mkdir -p "$ROOTFS/home/pienzo"
cp -r /usr/share/pienzo/skel/* "$ROOTFS/home/pienzo/"

# 14. Permissions
chroot "$ROOTFS" chown -R pienzo:pienzo /home/pienzo

# 15. Wine prefix auto-setup (create script, not execute in build)
cat > "$ROOTFS/home/pienzo/.local/bin/pienzo-wine-setup" << 'WINE_SETUP_EOF'
#!/bin/sh
PREFIX_DIR="$HOME/.wine-pienzo"
WINE_BIN="wine"
WINETRICKS_BIN="winetricks"
export WINEPREFIX="$PREFIX_DIR"
export WINEARCH="win64"
export WINEDEBUG="-all"
export WINESYNC="1"
export WINE_LARGE_ADDRESS_AWARE="1"
export DXVK_HUD="0"
export DXVK_LOG_LEVEL="none"
export VKD3D_CONFIG="no_upload_hvv"

if [ -d "$PREFIX_DIR" ] && [ -f "$PREFIX_DIR/system.reg" ]; then
    exit 0
fi

notify-send "Pienzo Wine" "Creating Wine prefix..." 2>/dev/null || true
"$WINE_BIN" wineboot --init 2>/dev/null
sleep 2
for i in 1 2 3 4 5; do
    if "$WINE_BIN" wineserver -w 2>/dev/null; then break; fi
    sleep 1
done

cat > /tmp/pienzo_wine_reg.reg << 'REG_EOF'
Windows Registry Editor Version 5.00
[HKEY_CURRENT_USER\Software\Wine\Drivers]
"Audio"="alsa"
"Graphics"="opengl"
[HKEY_CURRENT_USER\Software\Wine\Direct3D]
"csmt"="enabled"
"render"="opengl"
"videomemorysize"="1024"
"strict_draw_ordering"="disabled"
"always_offscreen"="disabled"
"use_compute_shaders"="enabled"
"max_version_gl"="46000"
[HKEY_CURRENT_USER\Software\Wine\D3D12]
"enable"="1"
[HKEY_CURRENT_USER\Software\Wine\Vulkan]
"enable"="1"
[HKEY_CURRENT_USER\Software\Wine\Direct3D\DXVK]
"enable"="1"
"hud"="0"
"log_level"="none"
[HKEY_CURRENT_USER\Software\Wine\Direct3D\VKD3D]
"enable"="1"
[HKEY_CURRENT_USER\Control Panel\Desktop]
"FontSmoothing"="2"
"FontSmoothingType"="2"
"FontSmoothingGamma"="1000"
"FontSmoothingOrientation"="1"
[HKEY_CURRENT_USER\Software\Wine\WineDbg]
"ShowCrashDialog"="0"
REG_EOF

"$WINE_BIN" regedit /tmp/pienzo_wine_reg.reg 2>/dev/null
rm /tmp/pienzo_wine_reg.reg
"$WINETRICKS_BIN" --unattended corefonts dxvk vkd3d 2>/dev/null || true

"$WINE_BIN" regedit /dev/stdin << 'REG_EOF' 2>/dev/null
Windows Registry Editor Version 5.00
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders]
"Desktop"="Z:\\home\\$(whoami)\\Desktop"
"Documents"="Z:\\home\\$(whoami)\\Documents"
"Downloads"="Z:\\home\\$(whoami)\\Downloads"
"Music"="Z:\\home\\$(whoami)\\Music"
"Pictures"="Z:\\home\\$(whoami)\\Pictures"
"Videos"="Z:\\home\\$(whoami)\\Videos"
REG_EOF

cat > "$HOME/.local/bin/pienzo-wine-run" << 'LAUNCHER_EOF'
#!/bin/sh
export WINEPREFIX="$HOME/.wine-pienzo"
export WINEARCH="win64"
export WINEDEBUG="-all"
export WINESYNC="1"
export WINE_LARGE_ADDRESS_AWARE="1"
export DXVK_HUD="0"
export DXVK_LOG_LEVEL="none"
export VKD3D_CONFIG="no_upload_hvv"
if [ ! -d "$WINEPREFIX" ]; then
    pienzo-wine-setup
fi
exec wine "$@"
LAUNCHER_EOF

chmod +x "$HOME/.local/bin/pienzo-wine-run"

cat > "$HOME/.local/bin/pienzo-wine-wrapper" << 'WRAPPER_EOF'
#!/bin/sh
export WINEPREFIX="$HOME/.wine-pienzo"
export WINEARCH="win64"
export WINEDEBUG="-all"
export WINESYNC="1"
notify-send -i wine "Pienzo Wine" "Starting Windows app..." 2>/dev/null
exec wine start /unix "$@"
WRAPPER_EOF

chmod +x "$HOME/.local/bin/pienzo-wine-wrapper"

cat > "$HOME/.local/share/applications/pienzo-wine.desktop" << 'DESKTOP_EOF'
[Desktop Entry]
Type=Application
Name=Pienzo Wine Windows Program Loader
Exec=/home/pienzo/.local/bin/pienzo-wine-wrapper %f
Icon=wine
MimeType=application/x-ms-dos-executable;application/x-msi;application/x-ms-shortcut;application/x-wine-extension-ini;application/x-wine-extension-msp;application/x-wine-extension-appref-ms;
NoDisplay=false
StartupNotify=true
Terminal=false
Categories=System;Emulator;
Comment=Run Windows executables with Wine
DESKTOP_EOF

chroot "$ROOTFS" update-desktop-database /home/pienzo/.local/share/applications

# 16. Calamares branding
mkdir -p "$ROOTFS/usr/share/calamares/branding/pienzo"
cat > "$ROOTFS/usr/share/calamares/branding/pienzo/branding.desc" << 'CAL_EOF'
---
componentName: "pienzo"
welcomeTitle: "Welcome to Pienzo OS Installer"
welcomeText: "This installer will guide you through installing Pienzo OS on your computer."
productName: "Pienzo OS"
shortVersion: "1.0"
version: "1.0.0"
icon: "pienzo-logo.svg"
background: "background.png"
splash: "splash.png"
CAL_EOF

# 17. Initramfs with plymouth
chroot "$ROOTFS" update-initramfs -u -k all

# 18. GRUB background
mkdir -p "$ROOTFS/boot/grub"
convert -size 1920x1080 xc:"#1e1e2e" -fill "#89b4fa" -font Inter-Bold -pointsize 72 -gravity center -annotate +0+0 "Pienzo OS" "$ROOTFS/boot/grub/pienzo-grub.png" 2>/dev/null || true

# 19. Set default target to graphical
chroot "$ROOTFS" systemctl set-default graphical.target

echo "[post-install] Complete."