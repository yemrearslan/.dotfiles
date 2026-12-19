#!/system/bin/sh
# Connect Tailscale after boot (was ~/.termux/boot/start-tailscale.sh, which used adb shell).
# `emrix shell` is the phone's own adb shell: direct with root, Wireless debugging without.
emrix shell 'am force-stop com.tailscale.ipn; sleep 1
am start -n com.tailscale.ipn/.MainActivity; sleep 2
am broadcast -a com.tailscale.ipn.CONNECT_VPN -n com.tailscale.ipn/.IPNReceiver --ez connect true'
