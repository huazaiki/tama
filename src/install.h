#ifndef TAMA_INSTALL_H
#define TAMA_INSTALL_H

#include <limits.h>
#include <sys/stat.h>

#define TAMA_SUFFIX "/bin/tama"
#define TAMA_VERSION "0.3.0"

struct installation {
    char executable[PATH_MAX];
    char manifest[PATH_MAX];
    struct stat binary, record;
    int current_version;
};

int installation_paths(struct installation *app, const char *prefix);
int installation_verified(struct installation *app);
int manifest_write(int fd, const char *path, const struct stat *binary);
int backup_program(const struct installation *app, char backup[PATH_MAX]);
int same_identity(const char *path, const struct stat *original);
int uninstall(int yes);

#endif
