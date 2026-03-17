# Smart-Installer
Automated Installation of Tools on Linux Platform

📦 Smart VirtualBox Installer (Auto OS Detection)

This script provides a clean, automated, and reliable installation of the latest VirtualBox on Ubuntu/Debian systems. It is designed to handle real-world issues like broken DKMS builds, kernel mismatches, and outdated repository configurations.

🚀 Features

🔍 Auto OS Detection
Detects distribution and codename dynamically (Ubuntu/Debian)

🌐 Repository Validation
Verifies Oracle VirtualBox repo availability and falls back to a compatible release if needed

🧹 Clean Removal
Purges existing/broken VirtualBox and DKMS installations

🔧 System Repair
Fixes broken dpkg states and dependency issues automatically

📦 Latest Version Install
Fetches and installs the latest available VirtualBox package dynamically

⚙️ Kernel Compatibility Handling
Installs matching kernel headers and rebuilds modules via DKMS

🔐 Secure Boot Awareness
Detects Secure Boot status and warns if module loading may fail

📜 Logging
Full execution logs saved under /tmp for troubleshooting

🧠 Why This Script?

Default distro packages are often outdated and incompatible with newer kernels. This script ensures:

Stable installation using Oracle’s official repository

Reduced manual troubleshooting

Consistent behavior across environments

⚠️ Notes

Requires root privileges

Internet connectivity is mandatory

A reboot is recommended after installation

Secure Boot may block kernel modules unless configured properly
