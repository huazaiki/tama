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
    const char *cursor = task->tags, *tag;
    size_t length;
    int first = 1;
    while ((tag = task_next_tag(&cursor, &length))) {
        if (!first)
            putchar(',');
        fwrite(tag, 1, length, stdout);
        first = 0;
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

// Reject overlong encodings, surrogates and values above U+10FFFF.
static size_t utf8_sequence(const unsigned char *p, size_t remaining)
{
    if (*p < 0xc2 || *p > 0xf4)
        return 0;
    size_t n = *p < 0xe0 ? 2 : *p < 0xf0 ? 3 : 4;
    if (remaining < n)
        return 0;
    for (size_t i = 1; i < n; ++i)
        if ((p[i] & 0xc0) != 0x80)
            return 0;
    if ((*p == 0xe0 && p[1] < 0xa0) || (*p == 0xed && p[1] >= 0xa0) ||
        (*p == 0xf0 && p[1] < 0x90) || (*p == 0xf4 && p[1] >= 0x90))
        return 0;
    return n;
}

static void json_string(const char *text, size_t length)
{
    putchar('"');
    for (size_t i = 0; i < length; ++i) {
        unsigned char c = text[i];
        if (c >= 128) {
            size_t n = utf8_sequence((const unsigned char *)text + i, length - i);
            if (n) {
                fwrite(text + i, 1, n, stdout);
                i += n - 1;
            } else {
                fputs("\\ufffd", stdout);
            }
        } else if (c < 32)
            printf("\\u%04x", (unsigned)c);
        else {
            if (c == '"' || c == '\\')
                putchar('\\');
            putchar(c);
        }
    }
    putchar('"');
}

static void print_json_task(size_t depth, const struct task *task)
{
    printf("{\"id\":\"%s\",\"title\":", task->id);
    json_string(task->title, strlen(task->title));
    printf(",\"status\":\"%s\",\"priority\":\"%s\",\"path\":\"",
           task->status == STATUS_OPEN ? "OPEN" : "CLOSED", task->priority);
    task_path(stdout, depth, task->id);
    fputs("\",\"tags\":[", stdout);
    const char *cursor = task->tags, *tag;
    size_t length;
    int first = 1;
    while ((tag = task_next_tag(&cursor, &length))) {
        if (!first)
            putchar(',');
        json_string(tag, length);
        first = 0;
    }
    fputs("]}", stdout);
}

void print_json_tasks(size_t depth, const struct task *tasks, size_t count)
{
    putchar('[');
    for (size_t i = 0; i < count; ++i) {
        if (i)
            putchar(',');
        print_json_task(depth, &tasks[i]);
    }
    puts("]");
}
