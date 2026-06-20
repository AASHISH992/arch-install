#!/bin/bash
set -e

DISK="/dev/vda"
HOSTNAME="archvm"
USERNAME="magic"

echo "=== Partitioning disk ==="

parted -s $DISK mklabel gpt
parted -s $DISK mkpart ESP fat32 1MiB 513MiB
parted -s $DISK set 1 esp on
parted -s $DISK mkpart primary btrfs 513MiB 100%

sleep 2

echo "=== Formatting ==="

mkfs.fat -F32 ${DISK}1
mkfs.btrfs -f ${DISK}2

echo "=== Mounting ==="

mount ${DISK}2 /mnt

mkdir -p /mnt/boot

mount ${DISK}1 /mnt/boot

echo "=== Installing base system ==="

pacstrap -K /mnt \
base \
linux \
linux-firmware \
networkmanager \
sudo \
vim \
grub \
efibootmgr \
btrfs-progs \
xorg-server \
xorg-xinit \
i3-wm \
i3status \
dmenu \
xterm \
firefox \
alacritty

genfstab -U /mnt >> /mnt/etc/fstab

echo "=== Configuring system ==="

arch-chroot /mnt /bin/bash <<EOF

ln -sf /usr/share/zoneinfo/Asia/Kolkata /etc/localtime
hwclock --systohc

sed -i 's/#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen

echo "LANG=en_US.UTF-8" > /etc/locale.conf

echo "$HOSTNAME" > /etc/hostname

cat > /etc/hosts <<HOSTS
127.0.0.1 localhost
::1 localhost
127.0.1.1 $HOSTNAME.localdomain $HOSTNAME
HOSTS

echo "Set root password:"
passwd

useradd -m -G wheel -s /bin/bash $USERNAME

echo "Set password for $USERNAME:"
passwd $USERNAME

sed -i 's/# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

systemctl enable NetworkManager

echo "exec i3" > /home/$USERNAME/.xinitrc
chown $USERNAME:$USERNAME /home/$USERNAME/.xinitrc

grub-install \
    --target=x86_64-efi \
    --efi-directory=/boot \
    --bootloader-id=GRUB

grub-mkconfig -o /boot/grub/grub.cfg

EOF

echo
echo "Installation complete."
echo "Run:"
echo "umount -R /mnt"
echo "reboot"