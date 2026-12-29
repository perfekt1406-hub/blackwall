# the terminal logo in a real kitty: does it go on while something is typed (run by real.sh: SCRIPT=spin.sh)
kill $K; mkdir -p home/z; cat > home/z/.zshrc <<Z
PROMPT='> '
source $SRC/fetch/fetch.zsh
Z
mkdir -p home/.config/fastfetch; cp $SRC/fetch/fastfetch.jsonc home/.config/fastfetch/config.jsonc
kitty -o allow_remote_control=yes --listen-on unix:$T/k env ZDOTDIR=$T/home/z zsh >>kitty.log 2>&1 & k=$!; sleep 3; A="40,60 300x380"
t() { kitten @ --to unix:$T/k send-text "$1"; }
f() { grim -g "$A" $1; }; f s1.png; sleep .4; f s2.png; grim s-all.png
diff() { magick compare -metric AE $1 $2 null: 2>&1 | cut -d' ' -f1; }
echo "moves at the prompt: $(diff s1.png s2.png) pixels differ"
(for c in l s " " - l a " " / u s r; do t "$c"; sleep .1; done) & sleep .5; f s3.png; sleep .4; f s4.png; wait $!; echo "while typing: $(diff s3.png s4.png)"
t "\r"; sleep .6; f s5.png; sleep .4; f s6.png; grim s-ls.png; echo "after a command: $(diff s5.png s6.png)"
p=$k; a=$(awk '{print $14+$15}' /proc/$p/stat); sleep 5; b=$(awk '{print $14+$15}' /proc/$p/stat); echo "kitty: $(( (b - a) / 5 )) % of a core, $(awk '/VmRSS/{print int($2/1024)}' /proc/$p/status) MB"
t "nvim -u NONE\r"; sleep 1.2; grim s-nvim.png; t ":q\r"; sleep .5; t "clear\r"; sleep .5; grim s-clear.png
