#!/bin/bash

FOLDER_DIR="$1"
shift

TYPE="$1"
shift

echo "Downloading Files Type of $TYPE"

YT_LINKS=("$@")

echo "Folder_Dir = $FOLDER_DIR"
echo "The YT-Links:"

mkdir -p "$FOLDER_DIR"
cd "$FOLDER_DIR" || exit 1

for link in "${YT_LINKS[@]}"; do
    echo "Downloading Link: $link"
    if [ "$TYPE" = "Video" ]; then
        echo "Downloading Video"
        yt-dlp --cookies ~/cookies.txt -f "bestvideo[ext=mp4]+bestaudio[ext=m4a]/best" "$link"
    fi
    if [ "$TYPE" = "Audio" ]; then
        echo "Downloading Audio"
        yt-dlp --cookies ~/cookies.txt --extract-audio --audio-format mp3 "$link"
    fi
done

notify-send "Youtube Videos Download Completed" "Saved in Directory: $FOLDER_DIR"
