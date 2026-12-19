#include "cli.h"
#include "terminal.h"

int main(int argc, char **argv)
{
    int result = cli_run(argc, argv);
    if ((fflush(stdout) || ferror(stdout)) && !result) {
        print_error("Cannot write to stdout.");
        return 1;
    }
    return result;
}
