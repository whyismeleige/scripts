#!/bin/bash

# ============================================
# Video & Audio Transcoding Script
# Converts video files to DNxHD and audio files to WAV
# Compatible with DaVinci Resolve Free Version
# ============================================

if [ -z "$1" ]; then 
    echo "Source Directory Required"
    exit 1
fi

if [ -z "$2" ]; then
    echo "Destination Directory Required"
    exit 1
fi

# --- CONFIGURATION ---
SOURCE_DIR="/home/leige/$1"
DEST_DIR="/home/leige/$2"

# --- DEPENDENCY CHECK ---
for cmd in ffmpeg rsync; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "ERROR: $cmd is not installed. Please install it first."
        exit 1
    fi
done

# --- VALIDATE SOURCE DIRECTORY ---
if [[ ! -d "$SOURCE_DIR" ]]; then
    echo "ERROR: Source directory does not exist: $SOURCE_DIR"
    exit 1
fi

# --- NORMALIZE PATHS (remove trailing slashes) ---
SOURCE_DIR="${SOURCE_DIR%/}"
DEST_DIR="${DEST_DIR%/}"

# --- CREATE DESTINATION AND LOG DIRECTORIES ---
LOG_DIR="$DEST_DIR/.ffmpeg_logs"
mkdir -p "$DEST_DIR" "$LOG_DIR"

echo "========================================"
echo "Video & Audio Transcoding Script"
echo "========================================"
echo "Source: $SOURCE_DIR"
echo "Destination: $DEST_DIR"
echo ""

# ============================================
# STAGE 1: COPY OTHER FILES
# ============================================
echo "--- STAGE 1: Copying non-media files ---"
rsync -av --progress \
    --exclude='*.mp4' --exclude='*.MP4' \
    --exclude='*.mov' --exclude='*.MOV' \
    --exclude='*.mkv' --exclude='*.MKV' \
    --exclude='*.mts' --exclude='*.MTS' \
    --exclude='*.m2ts' --exclude='*.M2TS' \
    --exclude='*.avi' --exclude='*.AVI' \
    --exclude='*.webm' --exclude='*.WEBM' \
    --exclude='*.aac' --exclude='*.AAC' \
    --exclude='*.m4a' --exclude='*.M4A' \
    --exclude='*.mp3' --exclude='*.MP3' \
    --exclude='*.flac' --exclude='*.FLAC' \
    --exclude='*.ogg' --exclude='*.OGG' \
    --exclude='*.wma' --exclude='*.WMA' \
    "$SOURCE_DIR/" "$DEST_DIR/"

echo ""
echo "✓ Non-media files copied successfully"
echo ""

# ============================================
# STAGE 2: COUNT MEDIA FILES
# ============================================
echo "--- STAGE 2: Counting media files ---"

# Video extensions
VIDEO_EXTENSIONS=(-iname "*.mp4" -o -iname "*.mov" -o -iname "*.mkv" -o -iname "*.mts" -o -iname "*.m2ts" -o -iname "*.avi" -o -iname "*.webm")

# Audio extensions
AUDIO_EXTENSIONS=(-iname "*.aac" -o -iname "*.m4a" -o -iname "*.mp3" -o -iname "*.flac" -o -iname "*.ogg" -o -iname "*.wma")

mapfile -t VIDEO_FILES < <(find "$SOURCE_DIR" -type f \( "${VIDEO_EXTENSIONS[@]}" \))
mapfile -t AUDIO_FILES < <(find "$SOURCE_DIR" -type f \( "${AUDIO_EXTENSIONS[@]}" \))

TOTAL_VIDEO=${#VIDEO_FILES[@]}
TOTAL_AUDIO=${#AUDIO_FILES[@]}
TOTAL_FILES=$((TOTAL_VIDEO + TOTAL_AUDIO))

if [[ $TOTAL_FILES -eq 0 ]]; then
    echo "No media files found in source directory."
    exit 0
fi

echo "Found $TOTAL_VIDEO video file(s) to transcode"
echo "Found $TOTAL_AUDIO audio file(s) to transcode"
echo "Total: $TOTAL_FILES file(s)"
echo ""

# ============================================
# STAGE 3: TRANSCODE VIDEO FILES
# ============================================
if [[ $TOTAL_VIDEO -gt 0 ]]; then
    echo "--- STAGE 3: Transcoding videos to DNxHD ---"
    CURRENT=0
    VIDEO_SUCCESS=0
    VIDEO_FAILED=0

    for input_file in "${VIDEO_FILES[@]}"; do
        ((CURRENT++))
        
        # Calculate relative path from source
        rel_path="${input_file#$SOURCE_DIR/}"
        
        # Create output path with .mov extension
        output_file="$DEST_DIR/${rel_path%.*}.mov"
        output_dir="$(dirname "$output_file")"
        
        # Create output directory
        mkdir -p "$output_dir"
        
        # Create log file name (replace / with _)
        log_file="$LOG_DIR/video_$(echo "$rel_path" | tr '/' '_').log"
        
        # Display progress
        filename="$(basename "$input_file")"
        echo "[$CURRENT/$TOTAL_VIDEO] Processing: $filename"
        
        # Run ffmpeg with error handling
        if ffmpeg -i "$input_file" \
            -c:v dnxhd \
            -profile:v dnxhr_hq \
            -pix_fmt yuv422p \
            -c:a pcm_s16le \
            -y \
            "$output_file" &>"$log_file"; then
            
            echo "  ✓ Success: $rel_path"
            ((VIDEO_SUCCESS++))
        else
            echo "  ✗ FAILED: $rel_path"
            echo "    Check log: $log_file"
            ((VIDEO_FAILED++))
        fi
        
        echo ""
    done
else
    VIDEO_SUCCESS=0
    VIDEO_FAILED=0
fi

# ============================================
# STAGE 4: TRANSCODE AUDIO FILES
# ============================================
if [[ $TOTAL_AUDIO -gt 0 ]]; then
    echo "--- STAGE 4: Transcoding audio to WAV ---"
    CURRENT=0
    AUDIO_SUCCESS=0
    AUDIO_FAILED=0

    for input_file in "${AUDIO_FILES[@]}"; do
        ((CURRENT++))
        
        # Calculate relative path from source
        rel_path="${input_file#$SOURCE_DIR/}"
        
        # Create output path with .wav extension
        output_file="$DEST_DIR/${rel_path%.*}.wav"
        output_dir="$(dirname "$output_file")"
        
        # Create output directory
        mkdir -p "$output_dir"
        
        # Create log file name (replace / with _)
        log_file="$LOG_DIR/audio_$(echo "$rel_path" | tr '/' '_').log"
        
        # Display progress
        filename="$(basename "$input_file")"
        echo "[$CURRENT/$TOTAL_AUDIO] Processing: $filename"
        
        # Run ffmpeg to convert to WAV (48kHz, 16-bit PCM, stereo)
        if ffmpeg -i "$input_file" \
            -ar 48000 \
            -ac 2 \
            -c:a pcm_s16le \
            -y \
            "$output_file" &>"$log_file"; then
            
            echo "  ✓ Success: $rel_path"
            ((AUDIO_SUCCESS++))
        else
            echo "  ✗ FAILED: $rel_path"
            echo "    Check log: $log_file"
            ((AUDIO_FAILED++))
        fi
        
        echo ""
    done
else
    AUDIO_SUCCESS=0
    AUDIO_FAILED=0
fi

# ============================================
# FINAL REPORT
# ============================================
TOTAL_SUCCESS=$((VIDEO_SUCCESS + AUDIO_SUCCESS))
TOTAL_FAILED=$((VIDEO_FAILED + AUDIO_FAILED))

echo "========================================"
echo "TRANSCODING COMPLETE"
echo "========================================"
echo "VIDEO FILES:"
echo "  Total: $TOTAL_VIDEO"
echo "  Successful: $VIDEO_SUCCESS"
echo "  Failed: $VIDEO_FAILED"
echo ""
echo "AUDIO FILES:"
echo "  Total: $TOTAL_AUDIO"
echo "  Successful: $AUDIO_SUCCESS"
echo "  Failed: $AUDIO_FAILED"
echo ""
echo "OVERALL:"
echo "  Total files: $TOTAL_FILES"
echo "  Successful: $TOTAL_SUCCESS"
echo "  Failed: $TOTAL_FAILED"
echo ""
echo "Output directory: $DEST_DIR"
echo "Log directory: $LOG_DIR"
echo "========================================"

notify-send "DAVINCI TRANSCODING COMPLETE" "Video: $VIDEO_SUCCESS/$TOTAL_VIDEO successful\nAudio: $AUDIO_SUCCESS/$TOTAL_AUDIO successful\nFailed: $TOTAL_FAILED\n\nOutput: $DEST_DIR"

# Exit with error code if any files failed
if [[ $TOTAL_FAILED -gt 0 ]]; then
    exit 1
fi

exit 0