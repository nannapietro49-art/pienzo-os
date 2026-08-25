#!/bin/bash
# Build ISO from mkosi rootfs
set -euo pipefail

RUN_NUMBER="${1:-1}"
ROOTFS="pienzo-rootfs"
ISO_OUT="pienzo-os-${RUN_NUMBER}.iso"

# Prepare ISO structure
mkdir -p iso/boot/grub
mkdir -p iso/EFI/boot

# Copy kernel and initrd from rootfs (try multiple locations)
echo "Searching for kernel and initrd..."
KERNEL=$(find "${ROOTFS}" -name 'vmlinuz-*' -type f | head -1)
INITRD=$(find "${ROOTFS}" -name 'initrd.img-*' -o -name 'initramfs-*' -o -name 'initrd-*' | grep -v '.bak' | head -1)

if [ -z "$KERNEL" ] || [ -z "$INITRD" ]; then
    echo "ERROR: Could not find kernel or initrd"
    echo "Kernel search results:"
    find "${ROOTFS}" -name 'vmlinuz*' -type f
    echo "Initrd search results:"
    find "${ROOTFS}" -name 'initrd*' -o -name 'initramfs*' | grep -v '.bak'
    exit 1
fi

echo "Found kernel: $KERNEL"
echo "Found initrd: $INITRD"
cp "$KERNEL" iso/boot/vmlinuz
cp "$INITRD" iso/boot/initrd.img

# Create GRUB config for ISO boot
cat > iso/boot/grub/grub.cfg << 'GRUB_EOF'
set timeout=3
set default=0

menuentry "Pienzo OS Live" {
    linux /boot/vmlinuz quiet loglevel=0 rd.udev.loglevel=0 vt.global_cursor_default=0 plymouth.enable=1 splash
    initrd /boot/initrd.img
}

menuentry "Pienzo OS Live (nomodeset)" {
    linux /boot/vmlinuz quiet loglevel=0 rd.udev.loglevel=0 vt.global_cursor_default=0 plymouth.enable=1 splash nomodeset
    initrd /boot/initrd.img
}
GRUB_EOF

# Create standalone GRUB EFI image
grub-mkstandalone \
  --format=x86_64-efi \
  --output=iso/EFI/boot/bootx64.efi \
  --locales="" \
  --fonts="" \
  "boot/grub/grub.cfg"

# Create BIOS boot image
grub-mkstandalone \
  --format=i386-pc \
  --output=iso/boot/grub/i386-pc/core.img \
  --install-modules="linux normal iso9660 biosdisk memdisk search tar ls" \
  --modules="linux normal iso9660 biosdisk memdisk search tar ls" \
  --locales="" \
  --fonts="" \
  "boot/grub/grub.cfg"

# Create El Torito boot image for BIOS
cat > /tmp/grub-bios.cfg << 'BIOS_EOF'
search --set=root --file /boot/grub/grub.cfg
configfile /boot/grub/grub.cfg
BIOS_EOF

grub-mkstandalone \
  --format=i386-pc \
  --output=iso/boot/grub/bios.img \
  --locales="" \
  --fonts="" \
  "boot/grub/grub.cfg=/tmp/grub-bios.cfg"

# Copy rootfs as squashfs (for live boot)
echo "Creating squashfs..."
sudo mksquashfs "${ROOTFS}" iso/rootfs.squashfs -comp zstd -noappend

# Create final ISO with xorriso
echo "Creating ISO..."
xorriso -as mkisofs \
  -iso-level 3 \
  -full-iso9660-filenames \
  -volid "PIENZO_OS" \
  -publisher "Pienzo OS" \
  -eltorito-boot boot/grub/bios.img \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    --eltorito-catalog boot/grub/boot.cat \
  --eltorito-alt-boot \
    -e EFI/boot/bootx64.efi \
    -no-emul-boot \
    --eltorito-catalog EFI/boot/boot.cat \
  -output "${ISO_OUT}" \
  iso/

echo "ISO created: ${ISO_OUT}"