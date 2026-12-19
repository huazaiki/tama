#include "install.h"
#include "terminal.h"

#include <errno.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#ifdef __APPLE__
#include <mach-o/dyld.h>
#endif

static int running_program(char *path, struct stat *st)
{
#ifdef __APPLE__
    char raw[PATH_MAX];
    uint32_t capacity = sizeof raw;
    return !_NSGetExecutablePath(raw, &capacity) && realpath(raw, path) && !stat(path, st);
#else
    return realpath("/proc/self/exe", path) && !stat("/proc/self/exe", st);
#endif
}

static int same_file(struct stat a, struct stat b)
{
    return a.st_dev == b.st_dev && a.st_ino == b.st_ino;
}

static int identify(struct installation *app)
{
    char path[PATH_MAX];
    struct stat running;
    if (!running_program(path, &running))
        return 0;
    const char suffix[] = TAMA_SUFFIX;
    size_t length = strlen(path);
    if (length < sizeof suffix || strcmp(path + length - sizeof suffix + 1, suffix))
        return 0;
    path[length - sizeof suffix + 1] = 0;
    return installation_paths(app, path) && installation_verified(app) &&
           app->current_version && same_file(app->binary, running);
}

int uninstall(int yes)
{
    struct installation app, current;
    if (!identify(&app)) {
        print_error("Refusing to uninstall an unverified copy of tama.");
        return 1;
    }
    printf("Remove %s\n       %s\n", app.executable, app.manifest);
    if (!yes)
        fputs("Continue? [y/N] ", stdout);
    if (fflush(stdout) || ferror(stdout)) {
        print_error("Cannot display uninstall targets.");
        return 1;
    }
    if (!yes) {
        int first = getchar();
        int next = first == 'y' ? getchar() : first;
        if (first != 'y' || (next != '\n' && next != EOF) || ferror(stdin)) {
            puts("Cancelled.");
            return 0;
        }
    }
    if (!identify(&current) || strcmp(app.executable, current.executable) ||
        !same_file(app.binary, current.binary) || !same_file(app.record, current.record)) {
        print_error("Installation changed. Please retry.");
        return 1;
    }
    char backup[PATH_MAX];
    if (!backup_program(&app, backup)) {
        print_error("Cannot preserve the installed executable. Uninstall cancelled.");
        return 1;
    }
    if (unlink(app.executable)) {
        path_error(app.executable, strerror(errno));
        unlink(backup);
        return 1;
    }
    if (!same_identity(app.manifest, &app.record) || unlink(app.manifest)) {
        print_error("Cannot remove installation manifest.");
        if (link(backup, app.executable))
            path_error(backup, "Restore the executable from this backup.");
        else
            unlink(backup);
        return 1;
    }
    if (unlink(backup)) {
        path_error(backup, strerror(errno));
        return 1;
    }
    *strrchr(app.manifest, '/') = 0;
    if (rmdir(app.manifest) && errno != ENOTEMPTY && errno != EEXIST) {
        path_error(app.manifest, strerror(errno));
        return 1;
    }
    print_success("Uninstalled tama.");
    return 0;
}
