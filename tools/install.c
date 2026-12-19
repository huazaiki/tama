#include "install.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int absent(const char *path)
{
    struct stat st;
    return lstat(path, &st) && errno == ENOENT;
}

static int copy_program(const char *source, int fd)
{
    int input = open(source, O_RDONLY);
    if (input < 0)
        return 0;
    char buf[32768];
    ssize_t n;
    while ((n = read(input, buf, sizeof buf)) > 0)
        if (write(fd, buf, n) != n)
            break;
    close(input);
    return n == 0 && !fchmod(fd, 0755);
}

static int publish(struct installation *app, const char *source, int fresh)
{
    char program[PATH_MAX + 16], record[PATH_MAX + 16];
    snprintf(program, sizeof program, "%s.XXXXXX", app->executable);
    snprintf(record, sizeof record, "%s.XXXXXX", app->manifest);
    int fd = mkstemp(program);
    if (fd < 0)
        return 0;
    struct stat st;
    int ok = copy_program(source, fd) && !fstat(fd, &st);
    if (close(fd) || !ok)
        goto cleanup;
    fd = mkstemp(record);
    if (fd < 0)
        goto cleanup;
    ok = manifest_write(fd, app->executable, &st);
    if (close(fd) || !ok)
        goto cleanup_record;

    if (fresh) {
        if (link(program, app->executable))
            goto cleanup_record;
        if (link(record, app->manifest)) {
            if (same_identity(app->executable, &st))
                unlink(app->executable);
            goto cleanup_record;
        }
        unlink(program);
        unlink(record);
    } else {
        char backup[PATH_MAX];
        if (!installation_verified(app) || !backup_program(app, backup))
            goto cleanup_record;
        if (rename(program, app->executable)) {
            unlink(backup);
            goto cleanup_record;
        }
        if (!same_identity(app->manifest, &app->record) || rename(record, app->manifest)) {
            if (!same_identity(app->executable, &st) || rename(backup, app->executable))
                fprintf(stderr, "Previous executable preserved at %s\n", backup);
            goto cleanup_record;
        }
        if (unlink(backup))
            return 0;
    }
    return 1;

cleanup_record:
    unlink(record);
cleanup:
    unlink(program);
    return 0;
}

static int in_path(const char *dir)
{
    struct stat target, candidate;
    if (stat(dir, &target))
        return 0;
    const char *entry = getenv("PATH");
    while (entry && *entry) {
        size_t n = strcspn(entry, ":");
        char path[PATH_MAX];
        if (n < sizeof path) {
            memcpy(path, entry, n);
            path[n] = 0;
            if (!stat(n ? path : ".", &candidate) && candidate.st_dev == target.st_dev &&
                candidate.st_ino == target.st_ino)
                return 1;
        }
        entry = entry[n] ? entry + n + 1 : NULL;
    }
    return 0;
}

int main(int argc, char **argv)
{
    char prefix[PATH_MAX];
    struct installation app;
    if (argc != 3 || !realpath(argv[1], prefix) || !installation_paths(&app, prefix)) {
        fputs("Invalid installation directory.\n", stderr);
        return 1;
    }
    int fresh = absent(app.executable) && absent(app.manifest);
    if (!fresh && !installation_verified(&app)) {
        fprintf(stderr, "Refusing to overwrite an unverified installation: %s\n", app.executable);
        return 1;
    }
    if (!publish(&app, argv[2], fresh)) {
        fputs("Installation failed. Check permissions and available space.\n", stderr);
        return 1;
    }
    printf("Installed tama " TAMA_VERSION " at %s\n", app.executable);
    *strrchr(app.executable, '/') = 0;
    if (!in_path(app.executable))
        printf("Add %s to your PATH.\n", app.executable);
    return 0;
}
