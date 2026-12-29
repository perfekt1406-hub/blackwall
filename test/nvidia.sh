# the GPU reading uses an NVIDIA card when there is one (needs one: /proc/driver/nvidia/gpus), else the other graphics
F=/tmp/swayroot/usr/bin/nvidia-smi; stop() { pkill -P $QS -f "nvidia-smi"; }
ok "the real card at the start" 'q test gpu | grep -q nvidia' 'q test gpu'
printf '#!/bin/sh\necho 37; while sleep 1; do echo 37; done\n' > $F; chmod 755 $F; stop; sleep 1.5
ok "reader ended: the other graphics meanwhile" 'q test gpu | grep -q other' 'q test gpu'
sleep 17; ok "found again, with its load" '[ "$(q test gpu)" = "37 nvidia" ]' 'q test gpu'; grim -g "0,0 960x20" $T/top.png
rm $F; stop; true
