# a see-through terminal as a floating window: over a tiled one, in full screen and alone (run by real.sh: SCRIPT=float.sh)
shot() { sleep 1; grim $1.png; echo "$1: $(hyprctl clients -j | jq -c '.[]|select(.address=="'$A'")|{floating,fullscreen,at,size}')"; }
d() { hyprctl dispatch "hl.dsp.$1" | grep -v '^ok$'; }
walk() { d 'window.float({ action = "on" })'; d 'window.resize({ x = 900, y = 500 })'; d 'window.move({ x = 60, y = 90 })'; shot $1-over; d 'window.fullscreen({ mode = 0 })'; shot $1-full; d 'window.fullscreen({ mode = 0 })'; d 'window.move({ workspace = 2 })'; d 'window.center()'; shot $1-alone; d 'window.float({ action = "off" })'; shot $1-tiled; d 'window.move({ workspace = 1 })'; }
kitty sh -c 'cat /etc/os-release; sleep 60' >>kitty.log 2>&1 & sleep 2; A=$(hyprctl activewindow -j | jq -r .address)
walk new; L=$(magick new-alone.png -crop 880x480+520+350 +repage -colorspace gray -format "%[fx:int(mean*255)]" info:); [ "$L" -lt 30 ] && echo "floating terminal is dark: ok ($L)" || echo "FAIL floating terminal: wallpaper shows through ($L)"; hyprctl configerrors | head -5; true
