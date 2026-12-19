#include "install.h"
#include "terminal.h"
#include "cli.h"
#include "document.h"
#include "store.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char whitespace[] = " \t\r\n\v\f";

struct command_help {
    const char *name, *arguments, *description, *details;
};

static const char task_help[] = "Use a full HUID, task directory or TASK.md in the current task store.\n";

static const struct command_help commands[] = {
    {"init", "", "Initialize tasks/ in the current directory.", ""},
    {"new", " [--id] [-p N] [-t TAG]... [--] <title>...", "Create an open task and print its path by default.",
     "  --id             Print only the full HUID instead of the path.\n"
     "  -p, --priority N  Non-negative integer (default 100).\n"
     "  -t, --tag TAG     Repeat or separate tags with commas or spaces.\n"
     "  --                End options before a title starting with '-'.\n"},
    {"ls", " [DATE] [-c | -a] [-t TAG]... [--search TEXT] [--ids | --json]", "List open tasks, grouped by date on terminals.",
     "  DATE              Match 1 to 8 consecutive ASCII digits of the UTC HUID date (YYYYMMDD).\n"
     "                    Use before or after options, e.g. tama ls 1219 or tama ls -a 202612.\n"
     "  Terminals show newest dates first. NO_COLOR=1 keeps the tree without color.\n"
     "  Pipes and files keep flat path and line number rows. Within each day or across\n"
     "  flat results, lower priorities come first, then newer HUIDs.\n"
     "  -c, --closed      List closed tasks only.\n"
     "  -a, --all         List both open and closed tasks.\n"
     "      --json        Print task summaries as a JSON array.\n"
     "      --search TEXT Match a non-empty, case-sensitive literal substring of the title.\n"
     "      --ids         Print one full HUID per line.\n"
     "      --completion  Use alone to list all tasks as HUID, tab and title.\n"
     "  -t, --tag TAG     Match an exact, case-sensitive tag. Repeat to require all.\n"},
    {"show", " <HUID|PATH>", "Print the original Markdown document.", task_help},
    {"edit", " <HUID|PATH>", "Edit the task, even if its Markdown is invalid.", task_help},
    {"open", " <HUID|PATH>", "Reopen a task.", task_help},
    {"close", " <HUID|PATH>", "Mark a task as closed.", task_help},
    {"uninstall", " [--yes]", "Remove this verified installation.",
     "  --yes  Skip confirmation. Task stores are preserved.\n"},
    {"help", "", "Show this help.", ""}
};

static int is_help(const char *arg)
{
    return !strcmp(arg, "-h") || !strcmp(arg, "--help");
}

static const struct command_help *lookup(const char *name)
{
    for (size_t i = 0; i < sizeof commands / sizeof commands[0]; ++i)
        if (!strcmp(name, commands[i].name))
            return &commands[i];
    return NULL;
}

static int usage_error(const char *name, const char *reason)
{
    const struct command_help *cmd = lookup(name);
    print_error("%s\nUsage: tama %s%s", reason, name, cmd ? cmd->arguments : "");
    return 2;
}

static int help(const char *name)
{
    if (name) {
        const struct command_help *cmd = lookup(name);
        if (!cmd) {
            print_error("Unknown command '%s'. Run tama help.", name);
            return 2;
        }
        printf("Usage: tama %s%s\n\n%s\n%s", name, cmd->arguments,
               cmd->description, cmd->details);
        if (!strcmp(name, "edit"))
            puts("Uses TAMA_EDITOR, then EDITOR, then vi.");
        return 0;
    }
    puts("Usage: tama [command] [options]\n\nWithout a command, tama runs ls.\n\nCommands:");
    for (size_t i = 0; i < sizeof commands / sizeof commands[0]; ++i)
        printf("  %-12s%s\n", commands[i].name, commands[i].description);
    puts("  --help      Show this help.\n"
         "  --version   Print the version.\n\n"
         "Run tama <command> -h or --help for command options.\n"
         "Set NO_COLOR=1 to disable terminal colors.");
    return 0;
}

static int run_new(int argc, char **argv)
{
    int id_only = 0;
    const char *priority = NULL;
    char **tags = NULL;
    size_t count = 0;
    int result = 2;
    const char *reason = "Provide a non-empty, single-line title.";
    int i = 0;
    while (i < argc && argv[i][0] == '-') {
        const char *option = argv[i++];
        if (!strcmp(option, "--"))
            break;
        if (is_help(option)) {
            free(tags);
            return help("new");
        }
        if (!strcmp(option, "--id")) {
            id_only = 1;
            continue;
        }
        if (i == argc) {
            reason = "Unknown option or missing option value.";
            goto done;
        }
        char *value = argv[i++];
        if (!strcmp(option, "-p") || !strcmp(option, "--priority")) {
            if (priority || !*value || value[strspn(value, "0123456789")]) {
                reason = "Specify priority only once, as a non-negative integer.";
                goto done;
            }
            priority = value;
        } else if (!strcmp(option, "-t") || !strcmp(option, "--tag")) {
            char *state;
            const char separators[] = ", \t\r\n\v\f";
            char *tag = strtok_r(value, separators, &state);
            if (!tag) {
                reason = "Provide at least one non-empty tag.";
                goto done;
            }
            for (; tag; tag = strtok_r(NULL, separators, &state)) {
                size_t j = 0;
                while (j < count && strcmp(tags[j], tag))
                    ++j;
                if (j < count)
                    continue;
                char **next = realloc(tags, (count + 1) * sizeof *tags);
                if (!next) {
                    result = 1;
                    goto done;
                }
                tags = next;
                tags[count++] = tag;
            }
        } else {
            reason = "Unknown option. Use -- before a title starting with a dash.";
            goto done;
        }
    }

    int has_title = 0;
    for (int j = i; j < argc; ++j) {
        if (strpbrk(argv[j], "\r\n"))
            goto done;
        if (argv[j][strspn(argv[j], whitespace)])
            has_title = 1;
    }
    if (!has_title)
        goto done;

    char *document = document_new(argc - i, argv + i, priority ? priority : "100",
                                  count, tags);
    if (!document) {
        result = 1;
        goto done;
    }
    free(tags);
    result = store_new(document, id_only);
    free(document);
    return result;

done:
    free(tags);
    if (result == 2)
        return usage_error("new", reason);
    print_error("Cannot allocate task document.");
    return result;
}

static int run_list(int argc, char **argv)
{
    // Reuse consumed argument slots for tag values.
    struct list_options options = {.filter = OPEN_ONLY, .tags = argv};
    if (argc == 1 && !strcmp(argv[0], "--completion"))
        return store_list((struct list_options){.filter = ALL_TASKS, .format = LIST_COMPLETION});
    for (int i = 0; i < argc; ++i) {
        const char *arg = argv[i];
        if (is_help(arg))
            return help("ls");
        if (!strcmp(arg, "--") && i == argc - 1)
            break;
        if ((!strcmp(arg, "-a") || !strcmp(arg, "--all")) && options.filter != CLOSED_ONLY)
            options.filter = ALL_TASKS;
        else if ((!strcmp(arg, "-c") || !strcmp(arg, "--closed")) && options.filter != ALL_TASKS)
            options.filter = CLOSED_ONLY;
        else if (!strcmp(arg, "--ids") || !strcmp(arg, "--json")) {
            int json = !strcmp(arg, "--json");
            if (options.format == (json ? LIST_IDS : LIST_JSON))
                return usage_error("ls", "Use --ids or --json separately.");
            options.format = json ? LIST_JSON : LIST_IDS;
        } else if (!strcmp(arg, "--completion")) {
            return usage_error("ls", "Use --completion alone.");
        } else if (!strcmp(arg, "--search")) {
            if (++i == argc || !*argv[i])
                return usage_error("ls", "Expected non-empty TEXT after --search.");
            options.search = argv[i];
        } else if (!strcmp(arg, "-t") || !strcmp(arg, "--tag")) {
            if (++i == argc || !*argv[i])
                return usage_error("ls", "Expected TAG after -t or --tag.");
            options.tags[options.tag_count++] = argv[i];
        } else if (*arg != '-') {
            size_t digits = strspn(arg, "0123456789");
            if (options.date || !digits || digits > HUID_DATE_LENGTH || arg[digits])
                return usage_error("ls", "Expected one date fragment of 1 to 8 ASCII digits.");
            options.date = arg;
        } else {
            return usage_error("ls", "Use --all or --closed separately.");
        }
    }
    return store_list(options);
}

int cli_run(int argc, char **argv)
{
    if (argc == 1)
        return run_list(0, NULL);
    const char *command = argv[1];
    if (argc == 2 && (is_help(command) || !strcmp(command, "help")))
        return help(NULL);
    if (argc == 3 && is_help(argv[2]))
        return help(command);
    if (argc == 2 && !strcmp(command, "--version")) {
        puts("tama " TAMA_VERSION);
        return 0;
    }

    if (!strcmp(command, "uninstall")) {
        if (argc == 2 || (argc == 3 && !strcmp(argv[2], "--yes")))
            return uninstall(argc == 3);
        return usage_error(command, "Expected --yes or no arguments.");
    }

    if (argc == 2 && strcmp(argv[1], "init") == 0)
        return store_init();

    if (argc >= 2 && strcmp(argv[1], "new") == 0)
        return run_new(argc - 2, argv + 2);
    if (!strcmp(command, "ls"))
        return run_list(argc - 2, argv + 2);
    if (!strcmp(command, "show") || !strcmp(command, "edit") ||
        !strcmp(command, "open") || !strcmp(command, "close")) {
        int index = argc == 4 && !strcmp(argv[2], "--") ? 3 : 2;
        if (argc == index + 1 && (valid_id(argv[index]) || strchr(argv[index], '/') ||
                                  !strcmp(argv[index], ".") || !strcmp(argv[index], "..") ||
                                  !strcmp(argv[index], "TASK.md"))) {
            if (!strcmp(command, "show"))
                return store_show(argv[index]);
            if (!strcmp(command, "edit"))
                return store_edit(argv[index]);
            return store_update(argv[index], !strcmp(command, "open") ? STATUS_OPEN : STATUS_CLOSED);
        }
        return usage_error(command, "Expected one full HUID or task path.");
    }
    if (!strcmp(command, "init") || !strcmp(command, "help") ||
        !strcmp(command, "--version") || is_help(command))
        return usage_error(command, "Unexpected argument.");
    else
        print_error("Unknown command '%s'. Run tama help.", command);
    return 2;
}
