#ifndef TAMA_DOCUMENT_H
#define TAMA_DOCUMENT_H

#include "task.h"

#include <stddef.h>
#include <stdio.h>

char *document_new(int count, char **words, const char *priority,
                   size_t tag_count, char **tags);

struct diagnostic {
    size_t line;
    char message[128];
};

// Pass a zero-initialized task and call task_free even on parse failure.
const char *document_parse(FILE *file, struct task *task, struct diagnostic *diag);

int document_write_status(FILE *file, FILE *out, const struct task *task);
#endif
