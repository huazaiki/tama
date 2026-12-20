#include "store.h"
#include "editor.h"
#include "document.h"
#include "terminal.h"

#include <dirent.h>
#include <stdlib.h>

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <signal.h>
#include <string.h>
#include <time.h>
#include <sys/stat.h>
#include <unistd.h>

static const unsigned char readme[] = {
#include "readme.h"
};

static int fail(const char *path)
{
    path_error(path, strerror(errno));
    return 1;
}

static int same_file(struct stat a, struct stat b)
{
    return a.st_dev == b.st_dev && a.st_ino == b.st_ino;
}

static void rollback(int dir, const char *name, struct stat original, int flags)
{
    struct stat current;
    if (fstatat(dir, name, &current, AT_SYMLINK_NOFOLLOW) == 0 &&
        same_file(original, current))
        unlinkat(dir, name, flags);
}

static int create_file(int dir, const char *name, const void *data, size_t size)
{
    int fd = openat(dir, name, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0666);
    if (fd < 0)
        return -1;

    struct stat original;
    if (fstat(fd, &original) < 0) {
        int saved = errno;
        close(fd);
        errno = saved;
        return -1;
    }
    // Let write() report EFBIG so we can remove an incomplete document.
    signal(SIGXFSZ, SIG_IGN);
    const unsigned char *bytes = data;
    int error = 0;
    while (size) {
        ssize_t n = write(fd, bytes, size);
        if (n < 0 && errno == EINTR)
            continue;
        if (n <= 0) {
            error = n < 0 ? errno : EIO;
            break;
        }
        bytes += n;
        size -= (size_t)n;
    }
    if (close(fd) < 0 && !error)
        error = errno;
    if (error) {
        rollback(dir, name, original, 0);
        errno = error;
        return -1;
    }
    return 0;
}

int store_init(void)
{
    if (mkdir("tasks", 0777) < 0 && errno != EEXIST)
        return fail("tasks");
    int dir = open("tasks", O_RDONLY | O_DIRECTORY | O_NOFOLLOW);
    if (dir < 0)
        return fail("tasks");

    int result = 0;
    if (create_file(dir, "README.md", readme, sizeof readme) == 0)
        print_success("Initialize Successfully.");
    else if (errno == EEXIST) {
        struct stat info;
        if (fstatat(dir, "README.md", &info, AT_SYMLINK_NOFOLLOW) < 0)
            result = fail("tasks/README.md");
        else if (!S_ISREG(info.st_mode)) {
            path_error("tasks/README.md", "Not a regular file.");
            result = 1;
        } else
            print_success("Task store already initialized.");
    } else
        result = fail("tasks/README.md");
    close(dir);
    return result;
}

// Walk directory descriptors so lookup and creation share the same store.
static int find_store(size_t *depth)
{
    int dir = open(".", O_RDONLY | O_DIRECTORY);
    if (dir < 0)
        return -1;
    for (*depth = 0; ; ++*depth) {
        int store = openat(dir, "tasks", O_RDONLY | O_DIRECTORY | O_NOFOLLOW);
        if (store >= 0) {
            close(dir);
            return store;
        }
        if (errno != ENOENT)
            break;

        struct stat here, parent;
        if (fstatat(dir, ".git", &here, AT_SYMLINK_NOFOLLOW) == 0) {
            errno = ENOENT;
            break;
        }
        if (errno != ENOENT || fstat(dir, &here) < 0 ||
            fstatat(dir, "..", &parent, 0) < 0)
            break;
        if (same_file(here, parent)) {
            errno = ENOENT;
            break;
        }
        int next = openat(dir, "..", O_RDONLY | O_DIRECTORY);
        if (next < 0)
            break;
        close(dir);
        dir = next;
    }
    int error = errno;
    close(dir);
    errno = error;
    return -1;
}

static int reserve_id(int store, char *id, size_t size)
{
    // Check before mkdirat: rollback needs a verified directory descriptor.
    mode_t mask = umask(0777);
    umask(mask);
    if (mask & S_IRWXU) {
        print_error("Cannot create a usable task directory with this umask.");
        return 1;
    }
    for (int attempt = 0; attempt <= 3; ++attempt) {
        time_t now = time(NULL);
        struct tm utc;
        if (now == (time_t)-1 || !gmtime_r(&now, &utc) ||
            strftime(id, size, "%Y%m%d-%H%M%S", &utc) != HUID_LENGTH) {
            print_error("Cannot generate UTC task ID.");
            return 1;
        }
        if (mkdirat(store, id, 0777) == 0)
            return 0;
        if (errno != EEXIST)
            return fail(id);
        if (attempt < 3)
            sleep(1);
    }
    print_error("Failed to generate a unique task ID after 3 retries.");
    return 1;
}

static int open_store(size_t *depth)
{
    int store = find_store(depth);
    if (store < 0) {
        if (errno == ENOENT)
            print_error("No task store found. Run tama init first.");
        else
            fail("tasks");
    }
    return store;
}

static int task_feedback(size_t depth, const char *id, const char *message, int id_only)
{
    // The task is committed. Report a broken pipe as a feedback failure.
    signal(SIGPIPE, SIG_IGN);
    if (message)
        print_success(message);
    else if (id_only)
        puts(id);
    else {
        task_path(stdout, depth, id);
        puts("");
    }
    if (!fflush(stdout) && !ferror(stdout))
        return 0;
    task_error(depth, id, 0, "Operation completed, but writing to stdout failed.");
    return 1;
}

int store_new(const char *document, int id_only)
{
    size_t depth;
    int store = open_store(&depth);
    if (store < 0)
        return 1;

    char id[HUID_LENGTH + 1];
    int result = reserve_id(store, id, sizeof id);
    if (!result) {
        int task = openat(store, id, O_RDONLY | O_DIRECTORY | O_NOFOLLOW);
        struct stat original;
        if (task < 0 || fstat(task, &original) < 0) {
            result = fail(id);
        } else if (create_file(task, "TASK.md", document, strlen(document)) < 0) {
            result = fail(id);
            rollback(store, id, original, AT_REMOVEDIR);
        }
        if (task >= 0)
            close(task);
    }
    close(store);
    return result ? result : task_feedback(depth, id, NULL, id_only);
}

int valid_id(const char *id)
{
    return strlen(id) == HUID_LENGTH && id[HUID_DATE_LENGTH] == '-' &&
           strspn(id, "0123456789") == HUID_DATE_LENGTH &&
           strspn(id + HUID_TIME_OFFSET, "0123456789") == HUID_TIME_LENGTH;
}

static FILE *read_document(int dir)
{
    int fd = openat(dir, "TASK.md", O_RDONLY | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0)
        return NULL;
    struct stat st;
    if (fstat(fd, &st) == 0) {
        if (S_ISREG(st.st_mode)) {
            FILE *file = fdopen(fd, "r");
            if (file)
                return file;
        } else {
            errno = EINVAL;
        }
    }
    int error = errno;
    close(fd);
    errno = error;
    return NULL;
}

struct document_handle {
    int dir;
    FILE *file;
    struct stat original, store_identity;
};

static int open_task(int store, size_t depth, const char *id, struct document_handle *handle)
{
    handle->dir = openat(store, id, O_RDONLY | O_DIRECTORY | O_NOFOLLOW);
    handle->file = handle->dir < 0 ? NULL : read_document(handle->dir);
    if (handle->file && !fstat(fileno(handle->file), &handle->original) &&
        !fstat(store, &handle->store_identity))
        return 0;

    int error = errno;
    if (handle->file)
        fclose(handle->file);
    if (handle->dir >= 0)
        close(handle->dir);
    task_error(depth, id, 0, strerror(error));
    return 1;
}

static void close_task(struct document_handle *handle)
{
    fclose(handle->file);
    close(handle->dir);
}

static int read_task(int store, size_t depth, const char *id, struct task *task, int show)
{
    struct document_handle handle;
    if (open_task(store, depth, id, &handle))
        return 1;
    FILE *file = handle.file;
    struct diagnostic diag = {0};
    const char *error = document_parse(file, task, &diag);
    strcpy(task->id, id);
    if (!error && show) {
        if (fseek(file, 0, SEEK_SET))
            error = strerror(errno);
        char buffer[8192];
        size_t n;
        while (!error && (n = fread(buffer, 1, sizeof buffer, file)))
            if (fwrite(buffer, 1, n, stdout) != n)
                error = "output failed";
        if (ferror(file))
            error = "read failed";
    }
    close_task(&handle);
    if (!error)
        return 0;
    task_error(depth, id, diag.line, error);
    return 1;
}

static int task_directory_id(int store, int dir, char id[HUID_LENGTH + 1])
{
    struct stat target;
    if (fstat(dir, &target))
        return 0;
    int fd = openat(store, ".", O_RDONLY | O_DIRECTORY);
    if (fd < 0)
        return 0;
    DIR *entries = fdopendir(fd);
    if (!entries) {
        close(fd);
        return 0;
    }
    int found = 0;
    struct dirent *entry;
    while ((entry = readdir(entries))) {
        struct stat candidate;
        if (valid_id(entry->d_name) &&
            !fstatat(store, entry->d_name, &candidate, AT_SYMLINK_NOFOLLOW) &&
            same_file(target, candidate)) {
            strcpy(id, entry->d_name);
            found = 1;
            break;
        }
    }
    closedir(entries);
    return found;
}

// Walk every component, including those before "..". open_task checks TASK.md.
static int resolve_task(int store, const char *target, char id[HUID_LENGTH + 1])
{
    if (valid_id(target)) {
        strcpy(id, target);
        return 0;
    }
    char *path = strdup(target);
    if (!path)
        return fail(target);
    char *leaf = strrchr(path, '/');
    leaf = leaf ? leaf + 1 : path;
    if (!strcmp(leaf, "TASK.md"))
        *leaf = '\0';
    int flags = O_RDONLY | O_DIRECTORY | O_NOFOLLOW;
    int dir = open(target[0] == '/' ? "/" : ".", flags);
    char *state = NULL;
    for (char *part = strtok_r(path, "/", &state); dir >= 0 && part;
         part = strtok_r(NULL, "/", &state)) {
        int next = openat(dir, part, flags);
        close(dir);
        dir = next;
    }
    int matches = dir >= 0 && task_directory_id(store, dir, id);
    if (dir >= 0)
        close(dir);
    free(path);
    if (!matches)
        path_error(target, "Expected a task directory or TASK.md in the current task store.");
    return !matches;
}

int store_show(const char *target)
{
    size_t depth;
    int store = open_store(&depth);
    if (store < 0)
        return 1;
    struct task task = {0};
    char id[HUID_LENGTH + 1];
    int result = resolve_task(store, target, id) || read_task(store, depth, id, &task, 1);
    task_free(&task);
    close(store);
    return result;
}

static int has_tag(const char *tags, const char *wanted)
{
    size_t n, length = strlen(wanted);
    const char *tag;
    while ((tag = task_next_tag(&tags, &n)))
        if (n == length && !memcmp(tag, wanted, n))
            return 1;
    return 0;
}

static int matches(const struct task *task, struct list_options options)
{
    if ((options.filter == OPEN_ONLY && task->status != STATUS_OPEN) ||
        (options.filter == CLOSED_ONLY && task->status != STATUS_CLOSED))
        return 0;
    if (options.date) {
        char date[HUID_DATE_LENGTH + 1];
        memcpy(date, task->id, HUID_DATE_LENGTH);
        date[HUID_DATE_LENGTH] = '\0';
        if (!strstr(date, options.date))
            return 0;
    }
    if (options.search && !strstr(task->title, options.search))
        return 0;
    for (int i = 0; i < options.tag_count; ++i)
        if (!has_tag(task->tags, options.tags[i]))
            return 0;
    return 1;
}

static int compare_days(const struct task *a, const struct task *b)
{
    return strncmp(b->id, a->id, HUID_DATE_LENGTH);
}

static int compare_tree_tasks(const void *left, const void *right)
{
    int order = compare_days(left, right);
    return order ? order : compare_tasks(left, right);
}

int store_list(struct list_options options)
{
    size_t depth;
    int store = open_store(&depth);
    if (store < 0)
        return 1;
    DIR *dir = fdopendir(store);
    if (!dir) {
        fail("tasks");
        close(store);
        return 1;
    }

    int result = 0;
    struct task *tasks = NULL;
    size_t count = 0, capacity = 0;
    for (;;) {
        errno = 0;
        struct dirent *entry = readdir(dir);
        if (!entry) {
            if (errno)
                result = fail("tasks");
            break;
        }
        if (!valid_id(entry->d_name))
            continue;
        struct task task = {0};
        if (read_task(store, depth, entry->d_name, &task, 0)) {
            result = 1;
            task_free(&task);
            continue;
        }
        if (!matches(&task, options)) {
            task_free(&task);
            continue;
        }
        if (count == capacity) {
            capacity = capacity ? capacity * 2 : 16;
            struct task *next = realloc(tasks, capacity * sizeof *tasks);
            if (!next) {
                result = fail("tasks");
                task_free(&task);
                break;
            }
            tasks = next;
        }
        tasks[count++] = task;
    }
    closedir(dir);
    int tree = options.format == LIST_ROWS && terminal_tree();
    if (count > 1)
        qsort(tasks, count, sizeof *tasks, tree ? compare_tree_tasks : compare_tasks);
    if (tree) {
        if (count)
            print_tree_root(depth);
        for (size_t start = 0, end; start < count; start = end) {
            end = start + 1;
            while (end < count && !compare_days(tasks + start, tasks + end))
                ++end;
            print_tree_day(tasks + start, end - start, end == count);
        }
    } else if (options.format == LIST_JSON) {
        print_json_tasks(depth, tasks, count);
    } else {
        for (size_t i = 0; i < count; ++i) {
            if (options.format == LIST_IDS)
                puts(tasks[i].id);
            else if (options.format == LIST_COMPLETION)
                print_completion(&tasks[i]);
            else
                print_task(depth, &tasks[i]);
        }
    }
    for (size_t i = 0; i < count; ++i)
        task_free(&tasks[i]);
    free(tasks);
    return result;
}

static int same_time(struct timespec before, struct timespec after)
{
    return before.tv_sec == after.tv_sec && before.tv_nsec == after.tv_nsec;
}

static int unchanged(struct stat before, struct stat after)
{
    if (!same_file(before, after) || before.st_size != after.st_size)
        return 0;
#ifdef __APPLE__
    return same_time(before.st_mtimespec, after.st_mtimespec) &&
           same_time(before.st_ctimespec, after.st_ctimespec);
#else
    return same_time(before.st_mtim, after.st_mtim) &&
           same_time(before.st_ctim, after.st_ctim);
#endif
}

static int still_current(const struct document_handle *handle, const char *id)
{
    struct stat original, current;
    size_t depth;
    int store = find_store(&depth);
    if (store < 0)
        return 0;
    int matches = !fstat(store, &current) && same_file(handle->store_identity, current) &&
                  !fstat(handle->dir, &original) &&
                  !fstatat(store, id, &current, AT_SYMLINK_NOFOLLOW) &&
                  same_file(original, current);
    close(store);
    return matches;
}

static int replace_status(const struct document_handle *handle, const struct task *task)
{
    int dir = handle->dir;
    struct stat before = handle->original;
    char name[64];
    snprintf(name, sizeof name, ".TASK.md.%ld.tmp", (long)getpid());
    int fd = openat(dir, name, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0600);
    if (fd < 0)
        return fail(name);
    struct stat temp, current;
    if (fstat(fd, &temp)) {
        close(fd);
        return fail(name);
    }
    FILE *out = fdopen(fd, "w");
    if (!out) {
        fail(name);
        close(fd);
        goto cleanup;
    }
    // A file-size limit must also go through temporary-file cleanup.
    signal(SIGXFSZ, SIG_IGN);
    int failed = document_write_status(handle->file, out, task);
    if (fflush(out) || fchmod(fd, before.st_mode & 0777))
        failed = 1;
    if (fclose(out) || failed) {
        print_error("Cannot write updated task. Please retry.");
        goto cleanup;
    }
    if (!still_current(handle, task->id) ||
        fstatat(dir, name, &current, AT_SYMLINK_NOFOLLOW) || !same_file(temp, current) ||
        fstatat(dir, "TASK.md", &current, AT_SYMLINK_NOFOLLOW) || !unchanged(before, current)) {
        print_error("Task changed externally. Please retry.");
        goto cleanup;
    }
    if (!renameat(dir, name, dir, "TASK.md"))
        return 0;
    fail("TASK.md");
cleanup:
    rollback(dir, name, temp, 0);
    return 1;
}

int store_update(const char *reference, enum task_status target)
{
    size_t depth;
    int store = open_store(&depth);
    if (store < 0)
        return 1;
    struct document_handle handle;
    char id[HUID_LENGTH + 1];
    int result = resolve_task(store, reference, id) || open_task(store, depth, id, &handle);
    close(store);
    if (result)
        return result;
    struct task task = {0};
    strcpy(task.id, id);
    struct diagnostic diag = {0};
    const char *error = document_parse(handle.file, &task, &diag);
    const char *message;
    if (error) {
        result = 1;
        task_error(depth, id, diag.line, error);
    } else if (task.status == target) {
        message = target == STATUS_OPEN ? "Task is already open." : "Task is already closed.";
    } else if (!(handle.original.st_mode & (S_IWUSR | S_IWGRP | S_IWOTH))) {
        task_error(depth, id, 0, "Task document is read-only.");
        result = 1;
    } else {
        result = replace_status(&handle, &task);
        message = target == STATUS_OPEN ? "Open Successfully." : "Close Successfully.";
    }
    task_free(&task);
    close_task(&handle);
    return result ? result : task_feedback(depth, id, message, 0);
}

int store_edit(const char *target)
{
    size_t depth;
    int store = open_store(&depth);
    if (store < 0)
        return 1;
    struct document_handle handle;
    char id[HUID_LENGTH + 1];
    int result = resolve_task(store, target, id) || open_task(store, depth, id, &handle);
    close(store);
    if (result)
        return result;
    close_task(&handle);
    char *path = NULL;
    size_t length;
    FILE *stream = open_memstream(&path, &length);
    if (!stream) {
        print_error("Cannot allocate editor path.");
        return 1;
    }
    task_path(stream, depth, id);
    int failed = ferror(stream);
    if (fclose(stream) || failed) {
        free(path);
        print_error("Cannot build editor path.");
        return 1;
    }
    result = editor_run(path);
    free(path);
    return result;
}
