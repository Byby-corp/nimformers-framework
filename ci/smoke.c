/* Exercise a packaged C library and its worker without a GPU or model files. */
#include <assert.h>
#include <stdio.h>
#include "nimformers.h"

int main(void) {
    assert(nimf_abi_version() == NIMF_ABI_VERSION);
    NimfContext *cpu = nimf_context_create(NIMF_BACKEND_CPU);
    const float values[] = {1, 2, 3, 4};
    float result[4] = {0};
    assert(cpu && nimf_add(cpu, values, values, result, 4) == 0);
    for (int i = 0; i < 4; ++i) assert(result[i] == 2 * values[i]);
    nimf_context_destroy(cpu);

    /* A HALT-only program must return its input through the child process. */
    NimfParallel *group = nimf_parallel_create("[\"cpu\"]", NULL);
    NimfVmProgram *program = nimf_vm_create();
    uint32_t words[1];
    assert(group && program);
    assert(nimf_vm_emit(program, 0x01, 0, 0, 0, 0) == 0);
    assert(nimf_vm_words(program, words, 1) == 1);
    if (nimf_parallel_vm_run(group, words, 1, values, 4, 1, 1,
                             0, 0, NULL, NULL, result) != 0) {
        fprintf(stderr, "%s\n", nimf_last_error());
        return 1;
    }
    for (int i = 0; i < 4; ++i) assert(result[i] == values[i]);
    nimf_vm_destroy(program);
    nimf_parallel_destroy(group);
    printf("%s: CPU addition and parallel worker passed\n", nimf_version());
    return 0;
}
