SRC=$1; q() { qs -p "$SRC" ipc call "$@" 2>&1; }; key() { for k; do q test key "$k"; done; }; txt() { q test text; }; N=0; BAD=0
ok() { N=$((N+1)); if eval "$2"; then :; else BAD=$((BAD+1)); echo "FAIL $1"; [ -n "$3" ] && echo "     got: $(eval "$3" | head -14)"; fi; }
has() { txt | grep -qF -- "$1"; }
sum() { [ $BAD = 0 ] && echo "all $N screen checks pass" || echo "$BAD of $N screen checks FAILED"; }
