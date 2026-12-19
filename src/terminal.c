#include "terminal.h"

#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char reset[] = "\033[0m", red[] = "\033[31m", green[] = "\033[32m";
static const char yellow[] = "\033[33m", magenta[] = "\033[35m", cyan[] = "\033[36m";
static const char gray[] = "\033[90m";

static int colored(FILE *stream)
{
    const char *disabled = getenv("NO_COLOR");
    return (!disabled || !*disabled) && isatty(fileno(stream));
}

void print_success(const char *message)
{
    int color = colored(stdout);
    printf("%s%s%s\n", color ? green : "", message, color ? reset : "");
}

void print_error(const char *format, ...)
{
    int color = colored(stderr);
    if (color)
        fputs(red, stderr);
    va_list args;
    va_start(args, format);
    vfprintf(stderr, format, args);
    va_end(args);
    if (color)
        fputs(reset, stderr);
    fputc('\n', stderr);
}

void task_path(FILE *out, size_t depth, const char *id)
{
    for (size_t i = 0; i < depth; ++i)
        fputs("../", out);
    fprintf(out, "tasks/%s/TASK.md", id);
}

void path_error(const char *path, const char *message)
{
    if (colored(stderr))
        fputs(cyan, stderr);
    fputs(path, stderr);
    print_error(": %s", message);
}

void task_error(size_t depth, const char *id, size_t line, const char *message)
{
    if (colored(stderr))
        fputs(cyan, stderr);
    task_path(stderr, depth, id);
    if (line)
        fprintf(stderr, ":%zu", line);
    print_error(": %s", message);
}

void print_task(size_t depth, const struct task *task)
{
    int color = colored(stdout);
    const char *end = color ? reset : "";
    if (color)
        fputs(cyan, stdout);
    task_path(stdout, depth, task->id);
    const char *status = task->status == STATUS_OPEN ? "OPEN" : "CLOSED";
    const char *status_color = task->status == STATUS_OPEN ? green : gray;
    printf("%s:1: %s%s%s ", end, color ? status_color : "", status, end);
    printf("%s[P:%s]%s ", color ? yellow : "", task->priority, end);
    printf("%s[", color ? magenta : "");
    const char separators[] = ", \t\v\f";
    const char *tag = task->tags + strspn(task->tags, separators);
    while (*tag) {
        size_t length = strcspn(tag, separators);
        fwrite(tag, 1, length, stdout);
        tag += length;
        tag += strspn(tag, separators);
        if (*tag)
            putchar(',');
    }
    printf("]%s %s\n", end, task->title);
}

void print_completion(const struct task *task)
{
    printf("%s\t", task->id);
    for (const unsigned char *p = (const unsigned char *)task->title; *p; ++p)
        putchar(*p < 32 || *p == 127 ? ' ' : *p);
    putchar('\n');
}
