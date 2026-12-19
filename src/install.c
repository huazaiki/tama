#include "install.h"

#include <fcntl.h>
#include <inttypes.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static int directory(const char *path)
{
    struct stat st;
    return !lstat(path, &st) && S_ISDIR(st.st_mode);
}

int installation_paths(struct installation *app, const char *prefix)
{
    char path[PATH_MAX];
    const char *dirs[] = {"/bin", "/share", "/share/tama"};
    if (strpbrk(prefix, "\r\n") ||
        strlen(prefix) + sizeof "/share/tama/install.manifest" > sizeof path)
        return 0;
    for (size_t i = 0; i < sizeof dirs / sizeof dirs[0]; ++i) {
        strcpy(path, prefix);
        strcat(path, dirs[i]);
        if (!directory(path))
            return 0;
    }
    strcpy(app->executable, prefix);
    strcat(app->executable, TAMA_SUFFIX);
    strcpy(app->manifest, path);
    strcat(app->manifest, "/install.manifest");
    return 1;
}

static int describe(char *text, size_t capacity, const char *path, const struct stat *st)
{
#ifdef __APPLE__
    struct timespec modified = st->st_mtimespec;
#else
    struct timespec modified = st->st_mtim;
#endif
    return snprintf(text, capacity,
                    "executable=%s\nidentity=%ju:%ju:%jd:%jd:%ld\n", path,
                    (uintmax_t)st->st_dev, (uintmax_t)st->st_ino, (intmax_t)st->st_size,
                    (intmax_t)modified.tv_sec, modified.tv_nsec);
}

int manifest_write(int fd, const char *path, const struct stat *binary)
{
    char text[PATH_MAX + 256];
    int size = describe(text, sizeof text, path, binary);
    const char version[] = "version=" TAMA_VERSION "\n";
    return size > 0 && size < (int)sizeof text &&
           write(fd, version, sizeof version - 1) == (ssize_t)sizeof version - 1 &&
           write(fd, text, size) == size;
}

static int regular(const char *path, struct stat *st)
{
    return !lstat(path, st) && S_ISREG(st->st_mode) && st->st_nlink == 1;
}

int installation_verified(struct installation *app)
{
    if (!regular(app->executable, &app->binary) ||
        !regular(app->manifest, &app->record) || !(app->binary.st_mode & 0111))
        return 0;
    char expected[PATH_MAX + 256], actual[PATH_MAX + 320];
    int size = describe(expected, sizeof expected, app->executable, &app->binary);
    int fd = open(app->manifest, O_RDONLY | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0)
        return 0;
    ssize_t n = read(fd, actual, sizeof actual - 1);
    close(fd);
    if (n <= 0 || n != app->record.st_size || size <= 0 || size >= (int)sizeof expected)
        return 0;
    actual[n] = 0;
    if (strncmp(actual, "version=", 8))
        return 0;
    const char current[] = "version=" TAMA_VERSION "\n";
    app->current_version = !strncmp(actual, current, sizeof current - 1);
    const char *version = actual + 8;
    for (int i = 0; i < 3; ++i) {
        size_t digits = strspn(version, "0123456789");
        if (!digits || version[digits] != (i == 2 ? '\n' : '.'))
            return 0;
        version += digits + 1;
    }
    return version - actual + size == n && !memcmp(version, expected, size);
}

int same_identity(const char *path, const struct stat *original)
{
    struct stat st;
    return !lstat(path, &st) && st.st_ino == original->st_ino && st.st_dev == original->st_dev;
}

// Keep the previous inode available until both installation files are updated.
int backup_program(const struct installation *app, char backup[PATH_MAX])
{
    int n = snprintf(backup, PATH_MAX, "%s.old.%ld", app->executable, (long)getpid());
    if (n < 0 || n >= PATH_MAX || link(app->executable, backup))
        return 0;
    if (same_identity(backup, &app->binary) && same_identity(app->executable, &app->binary)
        && same_identity(app->manifest, &app->record))
        return 1;
    unlink(backup);
    return 0;
}
