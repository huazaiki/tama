#ifndef TAMA_STORE_H
#define TAMA_STORE_H
#include "task.h"

int store_init(void);
int store_new(const char *document, int id_only);

int valid_id(const char *id);
int store_edit(const char *id);
int store_update(const char *id, enum task_status target);
int store_show(const char *id);

enum filter { OPEN_ONLY, CLOSED_ONLY, ALL_TASKS };
int store_list(enum filter filter);

#endif
