#ifndef TAMA_TASK_H
#define TAMA_TASK_H

#include <sys/types.h>

enum task_status { STATUS_UNSET, STATUS_OPEN, STATUS_CLOSED };

struct task {
    char id[16];
    enum task_status status;
    off_t status_offset;
    char *title, *priority, *tags;
};

const char *task_next_tag(const char **cursor, size_t *length);
void task_free(struct task *task);
int compare_tasks(const void *left, const void *right);

#endif
