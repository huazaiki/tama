#ifndef TAMA_TASK_H
#define TAMA_TASK_H

#include <sys/types.h>

enum {
    HUID_DATE_LENGTH = 8,
    HUID_TIME_OFFSET = HUID_DATE_LENGTH + 1,
    HUID_TIME_LENGTH = 6,
    HUID_LENGTH = HUID_TIME_OFFSET + HUID_TIME_LENGTH
};

enum task_status { STATUS_UNSET, STATUS_OPEN, STATUS_CLOSED };

struct task {
    char id[HUID_LENGTH + 1];
    enum task_status status;
    off_t status_offset;
    char *title, *priority, *tags;
};

const char *task_next_tag(const char **cursor, size_t *length);
void task_free(struct task *task);
int compare_tasks(const void *left, const void *right);

#endif
