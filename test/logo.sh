# the logo sits in the middle of the top line
grim -g "0,0 1920x20" $T/top.png; grim -g "900,0 120x20" $T/mid.png
magick $T/mid.png -colorspace gray -threshold 45% -trim -format "%w %h %X %Y" info: > $T/logo; read w h x y < $T/logo; c=$((900 + ${x#+} + w / 2))
ok "logo in the middle" "[ $w -ge 9 ] && [ $w -le 20 ] && [ $c -ge 958 ] && [ $c -le 962 ]" "echo '$w x $h at $x $y, middle $c'"
q tui theme purple; sleep .5; grim -g "900,0 120x20" $T/mid2.png; echo "$w x $h at $x$y, middle $c"
