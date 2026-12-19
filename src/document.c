#include "document.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

char *document_new(int count, char **words, const char *priority,
                   size_t tag_count, char **tags)
{
    char *document = NULL;
    size_t length;
    FILE *stream = open_memstream(&document, &length);
    if (!stream)
        return NULL;
    fputs("#", stream);
    for (int i = 0; i < count; ++i)
        fprintf(stream, " %s", words[i]);
    fprintf(stream, "\n\n- STATUS: OPEN\n- PRIORITY: %s\n- TAGS:", priority);
    for (size_t i = 0; i < tag_count; ++i)
        fprintf(stream, "%c%s", i ? ',' : ' ', tags[i]);
    fputc('\n', stream);
    int failed = ferror(stream);
    if (fclose(stream) || failed) {
        free(document);
        return NULL;
    }
    return document;
}

static char *trim(char *s)
{
    const char spaces[] = " \t\v\f";
    s += strspn(s, spaces);
    size_t n = strlen(s);
    while (n && strchr(spaces, s[n - 1]))
        s[--n] = 0;
    return s;
}

struct property_lines {
    size_t status, priority, tags;
};

static const char *duplicate_property(struct diagnostic *diag, const char *key,
                                      size_t first)
{
    snprintf(diag->message, sizeof diag->message,
             "duplicate %s (first on line %zu)", key, first);
    return diag->message;
}

static const char *parse_property(char *line, off_t offset, struct task *task,
                                  struct property_lines *seen, size_t number,
                                  struct diagnostic *diag)
{
    if (strncmp(line, "- ", 2))
        return "expected property list";
    char *key = line + 2;
    char *value = strchr(key, ':');
    if (!value)
        return "missing property colon";
    *value++ = 0;
    key = trim(key);
    value = trim(value);
    if (!strcmp(key, "STATUS")) {
        if (seen->status)
            return duplicate_property(diag, key, seen->status);
        seen->status = number;
        task->status_offset = offset + (value - line);
        if (!strcmp(value, "OPEN"))
            task->status = STATUS_OPEN;
        else if (!strcmp(value, "CLOSED"))
            task->status = STATUS_CLOSED;
        else
            return "invalid STATUS (expected OPEN or CLOSED)";
        return NULL;
    }
    if (!strcmp(key, "PRIORITY")) {
        if (seen->priority)
            return duplicate_property(diag, key, seen->priority);
        seen->priority = number;
        if (!*value || value[strspn(value, "0123456789")])
            return "invalid PRIORITY";
        task->priority = strdup(value);
        return task->priority ? NULL : "out of memory";
    }
    if (!strcmp(key, "TAGS")) {
        if (seen->tags)
            return duplicate_property(diag, key, seen->tags);
        seen->tags = number;
        task->tags = strdup(value);
        return task->tags ? NULL : "out of memory";
    }
    return *key ? NULL : "empty property name";
}

const char *document_parse(FILE *file, struct task *task, struct diagnostic *diag)
{
    struct property_lines seen = {0};
    char *line = NULL;
    size_t capacity = 0, number = 0;
    ssize_t n;
    off_t offset = 0;
    const char *error = NULL;
    while ((n = getline(&line, &capacity, file)) >= 0) {
        ssize_t bytes = n;
        if (n && line[n - 1] == '\n') {
            line[--n] = 0;
            if (n && line[n - 1] == '\r')
                line[--n] = 0;
        }
        if (memchr(line, 0, n) || strchr(line, '\r')) {
            error = "invalid header";
            break;
        }
        ++number;
        if (number == 1) {
            if (strncmp(line, "# ", 2) || !*trim(line + 2))
                error = "invalid title";
            else if (!(task->title = strdup(trim(line + 2))))
                error = "out of memory";
        } else if (number == 2) {
            if (*trim(line))
                error = "expected blank line after title";
        } else if (!*trim(line)) {
            break;
        } else {
            error = parse_property(line, offset, task, &seen, number, diag);
        }
        offset += bytes;
        if (error) {
            diag->line = number;
            break;
        }
    }
    free(line);
    if (n < 0 && !feof(file))
        return "cannot read document";
    if (!error && (!task->status || !task->priority || !task->tags)) {
        snprintf(diag->message, sizeof diag->message, "missing %s%s%s%s%s",
                 task->status ? "" : "STATUS",
                 !task->status && !task->priority ? ", " : "",
                 task->priority ? "" : "PRIORITY",
                 !task->tags && (!task->status || !task->priority) ? ", " : "",
                 task->tags ? "" : "TAGS");
        return diag->message;
    }
    return error;
}

int document_write_status(FILE *file, FILE *out, const struct task *task)
{
    if (fseeko(file, 0, SEEK_SET))
        return 1;
    char buffer[16384];
    off_t remaining = task->status_offset;
    while (remaining > 0) {
        size_t n = remaining > (off_t)sizeof buffer ? sizeof buffer : (size_t)remaining;
        if (fread(buffer, 1, n, file) != n || fwrite(buffer, 1, n, out) != n)
            return 1;
        remaining -= n;
    }
    int opening = task->status == STATUS_CLOSED;
    if (fseeko(file, task->status_offset + (opening ? 6 : 4), SEEK_SET) ||
        fputs(opening ? "OPEN" : "CLOSED", out) == EOF)
        return 1;
    size_t n;
    while ((n = fread(buffer, 1, sizeof buffer, file)))
        if (fwrite(buffer, 1, n, out) != n)
            return 1;
    return ferror(file);
}
