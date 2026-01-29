#!/bin/bash

random_file=$(find ~/wallpapers -maxdepth 1 -type f | shuf -n 1)

matugen image $random_file & disown