# Poker timer

A poker tournament clock for a TV, run from a Raspberry Pi and controlled from a phone on the same Wi-Fi. No accounts and no cloud: the Pi serves the page and keeps the game.

It shows the time left, current and next blinds, breaks, players left, rebuys, average stack, pot and prizes, with a sound at one minute left and at each new level.

## Install on the Pi

```bash
sudo apt install -y git
git clone https://github.com/observethenoyes/poker-timer ~/poker-timer
bash ~/poker-timer/setup.sh
```

## Use

```bash
~/poker.sh          # show the timer on the TV and print the phone address
~/poker.sh update   # get the latest version, then show it
~/poker.sh off      # take it off the TV
```

Open the printed address on your phone to start, pause, skip levels, track players and rebuys, and change the blinds. In Settings you can also set a title for the TV and match the chip values and colours to your own set, show or hide a list of the poker hands, and choose the sound for a new level. The game and the title are saved only in `state.json` on the Pi, which git ignores and updates leave alone.

Anyone on the same network can control the clock, so don't forward port 8080 to the internet.

## Files

- `index.html`: the TV screen (`/?tv=1`) and the phone remote (`/`)
- `server.py`: serves the page and the shared game state, Python standard library only
- `setup.sh`: installs two services, `poker-web` (always on) and `poker-tv` (the TV browser). If a `qk-tv` service exists, `poker-tv` copies its settings, and starting one stops the other. Both get an invisible mouse pointer, through `zz-no-pointer.conf`.
- `poker.sh`: the launcher

## Look and feel

The colours are the variables on the `:root` line near the top of `index.html`. To try the page without a Pi, run `python3 server.py` and open `http://localhost:8080`.
