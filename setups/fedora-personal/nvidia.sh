#!/bin/bash

# Request administrator privileges upfront
sudo -v

# Enable Dynamic Power Management AND Video Memory Preservation for Wayland
echo "options nvidia NVreg_DynamicPowerManagement=0x02 NVreg_PreserveVideoMemoryAllocations=1" | sudo tee /etc/modprobe.d/nvidia-power-management.conf

# Enable systemd services for proper sleep and wake cycles
sudo systemctl enable nvidia-suspend.service nvidia-resume.service nvidia-hibernate.service

# KWin does not need KWIN_DRM_DEVICES: it picks the GPU wired to the laptop screen (Intel, boot_vga=1)
# as primary by itself, and the NVIDIA GPU stays suspended. Check with:
# cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status
# Hardcoding /dev/dri/cardN is also fragile: the numbers may swap between boots.

# Disable nvidia-settings autostart (Wayland specific)
# It runs `nvidia-settings -l` to load X11 settings, which fails on Wayland on every login.
# The package itself can't be removed: the driver depends on it. nvidia-smi comes from xorg-x11-drv-nvidia-cuda.
mkdir -p ~/.config/autostart
printf '[Desktop Entry]\nType=Application\nName=nvidia-settings\nHidden=true\n' > ~/.config/autostart/nvidia-settings-user.desktop

# Inform the user
echo "Setup complete. Please reboot your system."