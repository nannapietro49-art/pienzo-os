#!/bin/bash
# Pienzo OS - Prepare script (run in chroot before package install)

set -euo pipefail

echo "[prepare] Configuring Void repositories..."
xbps-install -S void-repo-nonfree void-repo-multilib

echo "[prepare] Updating base system..."
xbps-install -Su xbps
xbps-install -Su

echo "[prepare] Configuring minimal kernel for Intel Celeron N3350..."
mkdir -p /etc/kernel.d
cat > /etc/kernel.d/99-pienzo.config << 'KERNEL_EOF'
CONFIG_INTEL_IDLE=y
CONFIG_X86_INTEL_PSTATE=y
CONFIG_CPU_FREQ_GOV_ONDEMAND=y
CONFIG_CPU_FREQ_GOV_CONSERVATIVE=y
CONFIG_INTEL_PMC_CORE=y
CONFIG_INTEL_SOC_DTS_IOSF_CORE=y
CONFIG_INTEL_SOC_DTS_THERMAL=y
CONFIG_DRM_I915=y
CONFIG_DRM_I915_CAPTURE_ERROR=y
CONFIG_DRM_I915_COMPRESS_ERROR=y
CONFIG_DRM_I915_USERPTR=y
CONFIG_DRM_I915_GVT=y
CONFIG_DRM_I915_GVT_KVMGT=y
CONFIG_SND_HDA_INTEL=y
CONFIG_SND_HDA_CODEC_REALTEK=y
CONFIG_SND_HDA_CODEC_GENERIC=y
CONFIG_SND_HDA_CODEC_HDMI=y
CONFIG_SND_HDA_POWER_SAVE_DEFAULT=1
CONFIG_IWLWIFI=y
CONFIG_IWLMVM=y
CONFIG_IWLWIFI_LEDS=y
CONFIG_BT_INTEL=y
CONFIG_BT_HCIBTUSB_INTEL=y
CONFIG_MMC_SDHCI_PCI=y
CONFIG_MMC_SDHCI_ACPI=y
CONFIG_NVME_CORE=y
CONFIG_BLK_DEV_NVME=y
CONFIG_USB_XHCI_HCD=y
CONFIG_USB_EHCI_HCD=y
KERNEL_EOF

echo "[prepare] Done."