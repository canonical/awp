/* frama-c-patches 0013 (design/frama-c-upstream/0013.md): two indirect
   calls in one statement under one `calls` annotation. Stock: WP aborts with
   "Function 'log_m' has no result" (exit 4). Patched: each call is bound to
   the target of its own type, no abort. */
struct obj { int (*get)(struct obj *); };
struct ctx { void (*log)(struct ctx *, const char *, int); };
/*@ assigns \nothing; */ void log_m(struct ctx *c, const char *fmt, int v);
/*@ assigns \nothing; */ int get_m(struct obj *o);
/*@ requires \valid(ctx) && \valid(obj) && ctx->log == &log_m && obj->get == &get_m; */
void f(struct ctx *ctx, struct obj *obj) {
    //@ calls log_m, get_m;
    ctx->log(ctx, "%d", obj->get(obj));
}
