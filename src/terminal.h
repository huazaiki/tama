#ifndef TAMA_TERMINAL_H
#define TAMA_TERMINAL_H

#include "task.h"

#include <stdio.h>

void print_success(const char *message);
void print_error(const char *format, ...);
void path_error(const char *path, const char *message);
void task_error(size_t depth, const char *id, size_t line, const char *message);
void task_path(FILE *out, size_t depth, const char *id);
void print_json_tasks(size_t depth, const struct task *tasks, size_t count);
void print_completion(const struct task *task);
int terminal_tree(void);
void print_tree_root(size_t depth);
void print_tree_day(const struct task *tasks, size_t count, int last);
void print_task(size_t depth, const struct task *task);

#endif
