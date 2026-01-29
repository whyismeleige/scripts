#!/bin/bash

# Function to check if current workspace has any windows
has_windows() {
    local workspace=$1
    local window_count=$(hyprctl clients -j | jq "[.[] | select(.workspace.id == $workspace)] | length")
    [ "$window_count" -gt 0 ]
}

# Function to show/hide waybar
toggle_waybar() {
    if has_windows "$1"; then
        pkill -SIGUSR1 waybar  # Hide waybar
    else
        pkill -SIGUSR2 waybar  # Show waybar
    fi
}

# Get initial workspace
current_workspace=$(hyprctl activeworkspace -j | jq '.id')
toggle_waybar "$current_workspace"

# Listen to Hyprland events
socat -U - UNIX-CONNECT:/tmp/hypr/"$HYPRLAND_INSTANCE_SIGNATURE"/.socket2.sock | while read -r line; do
    case "$line" in
        workspace*|openwindow*|closewindow*|movewindow*)
            current_workspace=$(hyprctl activeworkspace -j | jq '.id')
            toggle_waybar "$current_workspace"
            ;;
    esac
done
