#!/usr/bin/env bash
# Instalator Arch Linux Portable na pendrive (pełny system z XFCE)
# UWAGA: Uzywasz na wlasne ryzyko. Skrypt pyta o wszystko zanim cos sformatuje.
 
set -e
 
echo "=== ARCH LINUX USB INSTALLER ==="
echo "Ten skrypt zainstaluje pelny Arch Linux na pendrive (sda)."
echo "Upewnij sie, ze pendrive to /dev/sda i nie masz tam waznych danych."
echo ""
 
lsblk -o NAME,SIZE,MODEL,TRAN
echo ""
read -p "Czy na pewno twoj pendrive to /dev/sda ? (tak/nie): " potwierdzenie
if [[ "$potwierdzenie" != "tak" ]]; then
    echo "Anulowano instalacje. Nic nie zostalo zmienione."
    exit 1
fi
 
echo ""
echo "Ostrzezenie: Wszystko na /dev/sda zostanie USUNIETE!"
read -p "Potwierdz jeszcze raz wpisujac 'USUN WSZYSTKO': " confirm2
if [[ "$confirm2" != "USUN WSZYSTKO" ]]; then
    echo "Anulowano. Nic nie zostalo zrobione."
    exit 1
fi
 
echo "OK, zaczynamy. Tworze partycje..."
sgdisk --zap-all /dev/sda
parted /dev/sda mklabel gpt
parted /dev/sda mkpart primary fat32 1MiB 513MiB
parted /dev/sda set 1 esp on
parted /dev/sda mkpart primary ext4 513MiB 100%
 
echo "Formatuje partycje..."
mkfs.vfat -F32 /dev/sda1
mkfs.ext4 -F /dev/sda2
 
echo "Montuje dysk..."
mount /dev/sda2 /mnt
mkdir -p /mnt/boot
mount /dev/sda1 /mnt/boot
 
echo "Instaluje podstawowy system..."
pacstrap /mnt base linux linux-firmware grub efibootmgr networkmanager sudo xfce4 lightdm lightdm-gtk-greeter nano
 
echo "Generuje fstab..."
genfstab -U /mnt >> /mnt/etc/fstab
 
echo "Konfiguruje system..."
arch-chroot /mnt /bin/bash <<'EOF'
ln -sf /usr/share/zoneinfo/Europe/Warsaw /etc/localtime
hwclock --systohc
echo "pl_PL.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=pl_PL.UTF-8" > /etc/locale.conf
echo "archusb" > /etc/hostname
echo "127.0.0.1 localhost" > /etc/hosts
echo "::1 localhost" >> /etc/hosts
echo "127.0.1.1 archusb.localdomain archusb" >> /etc/hosts
 
# Tworze uzytkownika liveuser
useradd -m -G wheel -s /bin/bash liveuser
echo "liveuser:archusb" | chpasswd
echo "%wheel ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/99_wheel
 
# Wlaczam uslugi
systemctl enable NetworkManager
systemctl enable lightdm
 
# Instalacja GRUB
grub-install --target=x86_64-efi --efi-directory=/boot --removable --bootloader-id=ARCHUSB || grub-install --target=i386-pc /dev/sda
grub-mkconfig -o /boot/grub/grub.cfg
 
EOF
 
echo "Czyszcze montowanie..."
umount -R /mnt
 
echo ""
echo "====================================="
echo "INSTALACJA ZAKONCZONA!"
echo "Mozesz odpalic komputer z pendrive (ARCHUSB)."
echo "Login: liveuser  Haslo: archusb"
echo "====================================="
 
