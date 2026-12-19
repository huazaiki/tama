#include "terminal.h"
#include "editor.h"

#include <ctype.h>
#include <errno.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>

extern char **environ;

// Split quoted arguments in place, without shell expansion.
static int arguments(char *src, char **argv, char *path)
{
    char *dst = src;
    size_t count = 0;
    while (*src) {
        if (isspace((unsigned char)*src)) {
            ++src;
            continue;
        }
        argv[count++] = dst;
        char quote = 0;
        while (*src) {
            char c = *src++;
            if (!quote && isspace((unsigned char)c))
                break;
            if (c == quote)
                quote = 0;
            else if (!quote && (c == '\'' || c == '"'))
                quote = c;
            else if (c == '\\' && quote != '\'') {
                if (!*src)
                    return 1;
                *dst++ = *src++;
            } else
                *dst++ = c;
        }
        if (quote)
            return 1;
        *dst++ = 0;
    }
    if (!count || !*argv[0])
        return 1;
    argv[count++] = path;
    argv[count] = NULL;
    return 0;
}

int editor_run(char *path)
{
    const char *command = getenv("TAMA_EDITOR");
    if (!command || !*command)
        command = getenv("EDITOR");
    if (!command || !*command)
        command = "vi";

    char *copy = strdup(command);
    char **argv = calloc(strlen(command) + 2, sizeof *argv);
    int result = 1;
    if (!copy || !argv) {
        print_error("%s: %s", "editor", strerror(errno));
    } else if (arguments(copy, argv, path)) {
        print_error("Invalid editor command.");
    } else {
        pid_t pid;
        int error = posix_spawnp(&pid, argv[0], NULL, NULL, argv, environ);
        if (error) {
            print_error("%s: %s", argv[0], strerror(error));
        } else {
            int status;
            pid_t child;
            do {
                child = waitpid(pid, &status, 0);
            } while (child < 0 && errno == EINTR);
            if (child < 0)
                print_error("%s: %s", "waitpid", strerror(errno));
            else if (!WIFEXITED(status) || WEXITSTATUS(status))
                print_error("Editor failed.");
            else
                result = 0;
        }
    }
    free(argv);
    free(copy);
    return result;
}
