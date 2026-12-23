# Installation

Diese Anleitung installiert die Config auf einem leeren Rechner: UEFI, eine verschlüsselte Festplatte, Hyprland.
Alle Befehle laufen im Terminal der NixOS-ISO, grafisch oder minimal ist egal.

**Schritt 4 löscht die komplette Festplatte.** Vorher Backups machen.

## Vorher wissen

| Was | Wert | Wo ändern |
|---|---|---|
| Benutzer | `castle` | `my.user` in `system/users.nix` |
| Hostname | `thinkpad` | `networking.hostName` in `system/networking.nix` |
| Startpasswort (Benutzer und root) | `password` | nach der Installation mit `passwd` |
| Ort der Config | `~/nix-config` | fest, der Ordner muss so heißen |
| Tastatur | US-Layout | siehe Kasten |

> **Tastatur:** Das installierte System benutzt beim Booten das US-Layout, auch bei der Abfrage der Festplatten-Passphrase.
> Deshalb auf der ISO **kein** `loadkeys de` ausführen. Sonst wird die Passphrase deutsch gesetzt und beim Booten amerikanisch abgefragt, und y/z sowie fast alle Sonderzeichen passen nicht mehr.

Voraussetzungen:

- USB-Stick mit einer aktuellen NixOS-ISO (x86_64)
- im BIOS: UEFI-Modus an, Secure Boot aus
- Internet
- alle lokalen Änderungen an der Config sind gepusht

## 1. ISO starten

Vom Stick booten, Terminal öffnen, root werden:

```sh
sudo -i
loadkeys us
```

In der grafischen ISO wirkt `loadkeys` nicht im Terminalfenster. Dort das Layout in den Einstellungen auf US stellen.

UEFI prüfen, der Befehl muss `UEFI ok` ausgeben:

```sh
[ -d /sys/firmware/efi ] && echo "UEFI ok"
```

## 2. Netzwerk

Mit Kabel ist nichts zu tun. Für WLAN `nmtui` starten und "Activate a connection" wählen.

```sh
ping -c3 nixos.org
```

## 3. Werkzeuge und Festplatte

```sh
export NIX_CONFIG="experimental-features = nix-command flakes"
nix-shell -p git gptfdisk
```

Alle weiteren Schritte in dieser Shell ausführen. Nach einem Neustart der ISO hier wieder anfangen und die Variablen neu setzen.

Richtige Festplatte suchen, am besten an der Größe zu erkennen:

```sh
lsblk -o NAME,SIZE,MODEL,TYPE,MOUNTPOINTS
```

Für NVMe:

```sh
export DISK=/dev/nvme0n1
export PART=${DISK}p
```

Für SATA:

```sh
export DISK=/dev/sda
export PART=$DISK
```

Den Benutzernamen setzen, gleich wie `my.user`:

```sh
export NEWUSER=castle
```

Kontrolle:

```sh
echo "$DISK ${PART}1 ${PART}2 $NEWUSER"
```

## 4. Partitionieren

**Ab hier ist alles auf `$DISK` weg.**

| Nr. | Größe | Zweck |
|---|---|---|
| 1 | 1 GiB | `/boot`, unverschlüsselt |
| 2 | Rest | verschlüsseltes System |

```sh
sgdisk --zap-all "$DISK"
sgdisk -n 1:0:+1G -t 1:ef00 -c 1:boot "$DISK"
sgdisk -n 2:0:0 -t 2:8309 -c 2:cryptroot "$DISK"
partprobe "$DISK"
lsblk "$DISK"
```

Eine Swap-Partition ist nicht nötig, die Config benutzt zram.

## 5. Verschlüsseln und formatieren

```sh
cryptsetup luksFormat --type luks2 "${PART}2"
cryptsetup open "${PART}2" cryptroot
```

Beim ersten Befehl `YES` in Großbuchstaben tippen und die Passphrase zweimal eingeben. Ohne diese Passphrase sind die Daten verloren, es gibt keinen Ersatzweg.

```sh
mkfs.fat -F32 -n boot "${PART}1"
mkfs.ext4 -L nixos /dev/mapper/cryptroot
```

## 6. Einhängen

```sh
mount /dev/mapper/cryptroot /mnt
mkdir -p /mnt/boot
mount -o umask=077 "${PART}1" /mnt/boot
findmnt -R /mnt
```

`findmnt` muss `/mnt` und `/mnt/boot` zeigen.

## 7. Hardware-Konfiguration

Die Config liest `/etc/nixos/hardware-configuration.nix` direkt von dort. Die Datei muss deshalb auch auf der ISO an dieser Stelle liegen.

```sh
nixos-generate-config --root /mnt
mkdir -p /etc/nixos
cp /mnt/etc/nixos/hardware-configuration.nix /etc/nixos/
grep luks /etc/nixos/hardware-configuration.nix
```

Es muss eine Zeile mit `boot.initrd.luks.devices."cryptroot"` erscheinen. Fehlt sie, **nicht weitermachen**, das System würde nicht booten. Dann Schritt 5 und 6 prüfen und den Schritt wiederholen.

Handgeschriebene Zeilen in der alten Datei sind nach einer Neuinstallation weg. Auf dem jetzigen Rechner steht dort zusätzlich:

```nix
hardware.tuxedo-drivers.enable = true;
```

Wird sie wieder gebraucht, in **beide** Dateien eintragen: `/etc/nixos/hardware-configuration.nix` und `/mnt/etc/nixos/hardware-configuration.nix`.

## 8. Config holen

```sh
mkdir -p "/mnt/home/$NEWUSER"
git clone https://github.com/evenegarerin/new-nix-config "/mnt/home/$NEWUSER/nix-config"
```

Jetzt bei Bedarf Benutzer und Hostname ändern:

```sh
cd "/mnt/home/$NEWUSER/nix-config"
nano system/users.nix
nano system/networking.nix
```

## 9. Installieren

Erst prüfen, ob die Config auswertbar ist. Das dauert etwas und muss mit einem Pfad auf `.drv` enden:

```sh
nix eval --impure --raw .#nixosConfigurations.default.config.system.build.toplevel.drvPath
```

Dann installieren:

```sh
nixos-install --flake .#default --impure --root /mnt --no-root-password
```

Bricht es ab, zum Beispiel wegen des Netzwerks, denselben Befehl noch einmal ausführen. Fertige Teile bleiben erhalten.

Zum Schluss die Dateien dem Benutzer geben. Das erst nach der Installation machen, sonst verweigert git root den Zugriff:

```sh
chown -R 1000:100 "/mnt/home/$NEWUSER"
chmod 700 "/mnt/home/$NEWUSER"
```

## 10. Neustart

```sh
cd /
umount -R /mnt
cryptsetup close cryptroot
reboot
```

Den Stick abziehen. Danach:

1. Grub startet NixOS.
2. Passphrase der Festplatte eingeben, US-Layout.
3. Hyprland startet von selbst und ist gesperrt. Mit `password` entsperren.

## 11. Direkt nach dem ersten Start

`Super + Enter` öffnet ein Terminal, `Super + Shift + /` zeigt alle Tastenkürzel.

**Passwörter ändern.** Erst das eigene, dann das von root:

```sh
passwd
sudo passwd root
```

`sudo` fragt in dieser Config immer nach dem **root-Passwort**, nicht nach dem eigenen. Beim zweiten Befehl ist das noch `password`.

**WLAN** bei Bedarf mit `nmtui` verbinden.

**Links und Rebuild prüfen:**

```sh
ls -l ~/.config/hypr
cd ~/nix-config
just switch
```

Der Link muss auf `~/nix-config/config/hypr` zeigen. `just switch` ist ab jetzt der normale Rebuild.

**Zum Pushen** auf SSH umstellen, der SSH-Key muss dafür bei GitHub hinterlegt sein:

```sh
git remote set-url origin git@github.com:evenegarerin/new-nix-config.git
```

**Optional:**

- Claude-Code-Einstellungen übernehmen, nur wenn es noch keine gibt: `cp -n ~/nix-config/config/claude/settings-template.json ~/.claude/settings.json`
- `nvim` einmal mit Internet starten, die Plugins werden dabei geladen
- KeePassXC-Datenbank zurückspielen, neomutt holt sich die Zugangsdaten von dort

## Wenn etwas nicht klappt

| Problem | Lösung |
|---|---|
| Passphrase wird beim Booten abgelehnt | US-Layout beachten: y und z sind vertauscht, Sonderzeichen liegen woanders |
| Rechner findet kein System | UEFI an und Secure Boot aus? Bootreihenfolge im BIOS prüfen |
| `hardware-configuration.nix is not present` | Schritt 7 wiederholen |
| `not owned by current user` bei `nixos-install` | `chown -R 0:0 "/mnt/home/$NEWUSER/nix-config"`, installieren, danach das `chown` aus Schritt 9 |
| Hyprland startet nicht | Mit `Strg + Alt + F2` auf eine andere Konsole wechseln und dort anmelden |
| Nach einem Rebuild ist etwas kaputt | In Grub eine ältere Generation starten oder `just rollback` |
| Eine Datei in `config/` ist kaputt | Rollback hilft nicht, die Dateien sind nur verlinkt. Mit git zurücksetzen |

### Installiertes System von der ISO aus reparieren

Schritte 1 bis 3 ausführen, **nicht** 4 und 5. Dann:

```sh
cryptsetup open "${PART}2" cryptroot
mount /dev/mapper/cryptroot /mnt
mount -o umask=077 "${PART}1" /mnt/boot
nixos-enter --root /mnt
```

Darin lassen sich zum Beispiel Passwörter mit `passwd castle` neu setzen.

## Benutzernamen später ändern

Vor der Installation reicht es, `my.user` zu ändern. Danach ist es umständlich: NixOS benennt Konten nicht um, sondern legt ein neues an, und das alte belegt weiter die feste uid 1000. Im Zweifel neu installieren.
