#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p "my project/sub dir" "my project/tasks"
cd "my project/sub dir"
file=$("$tama" new "Test paths")
dir=${file%/*}
id=${dir##*/}
absolute=$(pwd -P)/$dir
"$tama" show "$file" >out
cmp out "$file"
"$tama" show "$absolute/" >out
cmp out "$file"
printf '#!/bin/sh\ncat "$1" >opened\n' >editor
chmod +x editor
export TAMA_EDITOR=./editor
"$tama" edit "$file"
cmp opened "$file"
(
    cp editor "$dir/editor"
    cd "$dir"
    for ref in . TASK.md ./TASK.md "../$id/." ../"$id"//TASK.md; do
        "$tama" show "$ref" >out
        cmp out TASK.md
        "$tama" edit "$ref"
        cmp opened TASK.md
        rm opened
        "$tama" close "$ref"
        grep -qx -- '- STATUS: CLOSED' TASK.md
        "$tama" open "$ref"
        grep -qx -- '- STATUS: OPEN' TASK.md
    done
)
cp "$file" valid
"$tama" close "$file"
grep -qx -- '- STATUS: CLOSED' "$file"
touch -t 200001010000 "$file"
touch -r "$file" stamp
"$tama" close "$absolute/"
test ! "$file" -nt stamp
"$tama" open "$dir"
cmp valid "$file"
"$tama" open "$file"
printf 'broken' >"$file"
if "$tama" show "$file" >out 2>err; then exit 1; fi
test ! -s out
"$tama" edit "$absolute"
cmp opened "$file"
rm opened
cp valid "$file"
mkdir -p "../../other/tasks/$id" "../nested/tasks/$id" "$dir/files/$id"
ln -s ../tasks alias
ln -s "$id" ../tasks/link
for bad in "../../other/tasks/$id" "../nested/tasks/$id" "$dir/files/$id"; do
    cp "$file" "$bad/TASK.md"
done
cp "$file" "$dir/attachment"
for bad in "../../other/tasks/$id" "../nested/tasks/$id/TASK.md" "$dir/files/$id" \
           "$dir/attachment" "alias/$id" "../tasks/link/../$id/TASK.md"; do
    for cmd in edit show close open; do
        if "$tama" "$cmd" "$bad" >out 2>err; then exit 1; fi
        test -s err
        test ! -s out
        test ! -e opened
    done
done
echo "PASS: task paths and store boundaries"
