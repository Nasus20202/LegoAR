#!/bin/sh
# Synthesises the sound effects in assets/sounds with SoX.
set -eu
cd "$(dirname "$0")/../assets/sounds"

fmt="-r 44100 -b 16 -c 1"

# A plastic click: a short noise burst through a band-pass, plus a high tick.
sox -n $fmt click.wav synth 0.03 pinknoise band 2600 900 fade q 0.001 0.03 0.025
sox -n $fmt tick.wav synth 0.015 sine 4200 fade q 0.0005 0.015 0.012

sox -m click.wav tick.wav place.wav gain -n -3
sox place.wav remove.wav reverse pitch -300 gain -n -4
sox -n $fmt paint.wav synth 0.25 pinknoise highpass 3000 fade q 0.02 0.25 0.2 tremolo 30 60 gain -n -12
sox click.wav knock.wav pitch -700 lowpass 2500 gain -n -6
sox -n $fmt thud.wav synth 0.15 sine 90:45 fade q 0.002 0.15 0.12
sox -m click.wav thud.wav baseplate.wav gain -n -3

# A shot: a quick falling tone with a puff of air.
sox -n $fmt pop.wav synth 0.14 sine 900:140 fade q 0.001 0.14 0.11
sox -n $fmt puff.wav synth 0.1 pinknoise lowpass 1800 fade q 0.001 0.1 0.09
sox -m pop.wav puff.wav shoot.wav gain -n -4

# Many clicks scattered over half a second, like a pile of bricks falling apart.
parts=""
for delay in 0 0.03 0.05 0.09 0.12 0.16 0.21 0.27 0.33 0.4 0.48; do
	sox click.wav "part_$delay.wav" pitch "$(shuf -i 0-900 -n 1 | sed 's/^/-/')" pad "$delay"
	parts="$parts part_$delay.wav"
done
sox -m $parts thud.wav demolish.wav norm -2

rm click.wav tick.wav thud.wav pop.wav puff.wav part_*.wav
