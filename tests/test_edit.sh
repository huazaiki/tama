#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
id=20261218-154230
mkdir -p "tasks/$id" sub
echo broken >"tasks/$id/TASK.md"
cd sub
cat >"my editor" <<'END'
#!/bin/sh
set -eu
test "$#" = 3
test "$1" = --wait
test "$2" = 'a b;$HOME'
echo repaired >"$3"
END
chmod +x "my editor"
export EDITOR=false
export TAMA_EDITOR='"./my editor" --wait "a b;$HOME"'
"$tama" edit "$id"
grep -qx repaired "../tasks/$id/TASK.md"
unset TAMA_EDITOR
status=0
"$tama" edit "$id" >out 2>err || status=$?
test "$status" = 1
test -s err
unset EDITOR
mkdir bin
printf '#!/bin/sh\necho fallback >"$1"\n' >bin/vi
chmod +x bin/vi
PATH="$PWD/bin:$PATH" "$tama" edit "$id"
grep -qx fallback "../tasks/$id/TASK.md"
echo "PASS: editor selection, arguments and exit status"
