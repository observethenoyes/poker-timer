#!/bin/sh
# ./poker.sh          show the timer on the TV
# ./poker.sh update   get the latest version, then show it
# ./poker.sh off      take it off the TV
set -e
DIR=$(dirname "$(readlink -f "$0")")
case "$1" in
  off) sudo systemctl stop poker-tv; echo "Timer off"; exit ;;
  update) git -C "$DIR" pull --ff-only; sudo systemctl restart poker-web ;;
  "") ;;
  *) echo "Use: poker.sh [update|off]"; exit 1 ;;
esac
sudo systemctl restart poker-tv
echo "Timer starting on the TV, give it about 30 seconds."
echo "Phone remote: http://$(hostname -I | cut -d' ' -f1):8080"
