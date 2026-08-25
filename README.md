# Pienzo OS

A minimal, macOS/iOS-styled Linux distribution for low-end hardware (Intel Celeron N3350, 4GB RAM, 32GB storage).

## Features

- **Base**: Void Linux (glibc + runit) - lightweight, no systemd
- **Target RAM**: < 500 MB at idle (leaves ~3.5 GB for apps)
- **Desktop**: Openbox + tint2 (macOS top bar) + Plank (iOS dock)
- **Browser**: Falkon (QtWebEngine) - lightweight, adblock built-in
- **File Manager**: Thunar + xarchiver (archives)
- **Audio**: PipeWire + wireplumber + pasystray
- **Windows Apps**: Wine (auto-prefix, double-click .exe support)
- **Theme**: Custom "Pienzo" theme (Catppuccin Mocha colors)
- **Boot**: Plymouth splash + GRUB theme
- **Installer**: Calamares

## Quick Start (GitHub Actions)

1. Fork this repo
2. Go to Actions → Build Pienzo OS ISO → Run workflow
3. Download the `pienzo-os-iso` artifact when done
4. Write to USB: `sudo dd if=pienzo-os-*.iso of=/dev/sdX bs=4M status=progress conv=fsync`

## Local Build (Linux)

```bash
# Requires: mkosi, qemu-system-x86_64, ovmf
sudo mkosi --force
```

## Hardware Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | x86-64 (2 cores) | Intel Celeron N3350 / better |
| RAM | 2 GB | 4 GB |
| Storage | 16 GB | 32 GB+ |
| GPU | Intel HD Graphics | Intel HD 500+ |

## Default Credentials (Live ISO)

- User: `pienzo`
- Password: `pienzo`
- Sudo/doas: available

## What Works on N3350

✅ Office 2010/2013, older games (DX9/DX11 up to ~2018)  
✅ Windows utilities (Notepad++, 7-Zip, IrfanView, Foobar2000)  
✅ .NET 2.0-4.7 simple apps  
✅ Web browsing (Falkon, 3-4 tabs)  

❌ Anti-cheat games (Valorant, Fortnite, League)  
❌ DirectX 12 / Vulkan heavy games  
❌ Kernel-level drivers (VMware, some DRM)  
❌ Modern AAA games (Cyberpunk, Starfield)  
❌ Adobe Creative Cloud, heavy CAD  

## Customization

- Theme: `~/.themes/Pienzo/`
- Openbox: `~/.config/openbox/`
- Tint2: `~/.config/tint2/`
- Picom: `~/.config/picom/`
- Plank: `~/.config/plank/`

## License

MIT