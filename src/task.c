#include "task.h"

#include <stdlib.h>
#include <string.h>

void task_free(struct task *task)
{
    free(task->title);
    free(task->priority);
    free(task->tags);
}

int compare_tasks(const void *left, const void *right)
{
    const struct task *a = left, *b = right;
    // Compare decimal strings without imposing a machine integer limit.
    const char *x = a->priority + strspn(a->priority, "0");
    const char *y = b->priority + strspn(b->priority, "0");
    size_t nx = strlen(x), ny = strlen(y);
    if (nx != ny)
        return nx < ny ? -1 : 1;
    int order = strcmp(x, y);
    return order ? order : strcmp(b->id, a->id);
}
