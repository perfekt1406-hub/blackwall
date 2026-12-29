# the GPU reading uses an NVIDIA card when there is one (needs one: /proc/driver/nvidia/gpus), else the other graphics
F=/tmp/swayroot/usr/bin/nvidia-smi; stop() { pkill -P $QS -f "nvidia-smi"; }
ok "the real card at the start" 'q test gpu | grep -q nvidia' 'q test gpu'
printf '#!/bin/sh\necho 37, 61; while sleep 1; do echo 37, 61; done\n' > $F; chmod 755 $F; stop; sleep 1.5
ok "reader ended: the other graphics meanwhile" 'q test gpu | grep -q other' 'q test gpu'
sleep 17; ok "found again, with its load and temperature" '[ "$(q test gpu)" = "37 nvidia 61" ]' 'q test gpu'; grim -g "0,0 1920x20" $T/top.png; ok "processor temperature" '[ "$(q test heat)" -gt 0 ]' 'q test heat'; q test heat >/dev/null; grim -g "0,0 1920x20" $T/hot.png
rm $F; stop; true
