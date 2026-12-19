# Write a checksum line for the named archive in the current directory.
archive_checksum() {
    if command -v sha256sum >/dev/null; then
        sha256sum "$1"
    else
        shasum -a 256 "$1"
    fi
}
