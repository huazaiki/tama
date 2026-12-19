#ifndef TAMA_STORE_H
#define TAMA_STORE_H
#include "task.h"

int store_init(void);
int store_new(const char *document, int id_only);

int valid_id(const char *id);
int store_edit(const char *reference);
int store_update(const char *reference, enum task_status target);
int store_show(const char *reference);

enum filter { OPEN_ONLY, CLOSED_ONLY, ALL_TASKS };
struct list_options {
    enum filter filter;
    int tag_count;
    enum { LIST_ROWS, LIST_IDS, LIST_JSON, LIST_COMPLETION } format;
    char **tags;
    const char *search;
    const char *date;
};
int store_list(struct list_options options);

#endif
