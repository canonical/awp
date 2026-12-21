/* The callee's unit: the shortcut. A read-only trace of a confined task is
   refused, whatever the stub says. */
int may_trace(int traced, int mode) {
    if (traced < 0)
        return -13;
    return (mode & 1) ? 0 : -1;
}
