#!/bin/sh
# Prints an app's memory footprint in MB, as Activity Monitor counts it, 3 s after its window shows.
# usage: memory.sh OWNER APP
set -eu
case "$2" in */*) plasma-window "$1" open -n "$2" ;; *) plasma-window "$1" open -n -a "$2" ;; esac >/dev/null
sleep 3
pid=$(pgrep -nx "$1")
sudo -n footprint -p "$pid" --format bytes 2>/dev/null | awk '/phys_footprint:/{v=$2} /Footprint:/ && !v {for(i=1;i<=NF;i++) if($i=="Footprint:") v=$(i+1)} END{if(!v) exit 1; printf "%.2f\n", v/1048576}'
