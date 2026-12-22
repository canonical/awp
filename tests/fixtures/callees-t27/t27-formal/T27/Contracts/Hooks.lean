import T27.System.Trace

namespace T27
open Cleanroom

def c_trace_hook : Contract :=
  .codes 1 "trace_hook" 0 [-1, -13]

def c_may_trace : Contract :=
  .codes 1 "may_trace" 0 [-1, -13]

end T27
