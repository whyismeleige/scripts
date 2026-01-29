#!/bin/bash

BACKUP_DIR=~/Backup/android-backups/backup-$(date +%Y-%m-%d)
mkdir -p "$BACKUP_DIR"

echo "Starting Android backup..."

# Full ADB backup
echo "Creating full backup..."
adb backup -apk -shared -all -f "$BACKUP_DIR/full-backup.ab"

# Pull specific folders
echo "Backing up storage..."
adb pull /sdcard/DCIM "$BACKUP_DIR/DCIM"
adb pull /sdcard/Pictures "$BACKUP_DIR/Pictures"
adb pull /sdcard/WhatsApp "$BACKUP_DIR/WhatsApp"
adb pull /sdcard/Download "$BACKUP_DIR/Download"
adb pull /sdcard/Documents "$BACKUP_DIR/Documents"

echo "Backup complete: $BACKUP_DIR"