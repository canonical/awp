# toyguard

toyguard is a toy security module for the fixture of depth format 3. It
confines processes by profile: a confined process may open a path only when
its profile allows the path, and every denial is audited.

The policy language is described at https://toyguard.example.org/docs/policy.html
and the project lives at https://gitlab.com/toyguard/toyguard (the source,
which is never a seed). How toyguard plugs into the framework is described
in Documentation/lsm.rst.

## Profiles

A profile names the paths a process may open, the capabilities it may use
and the signals it may send. A process is confined when it runs under a
profile; an unconfined process is not mediated by toyguard at all. A profile
is loaded by the administrator, replaced atomically, and removed only when
no process runs under it.

## Denials

When a confined process asks for something its profile does not allow,
toyguard denies the request and writes one audit record. The record names
the profile, the request, the object and the answer. A denial is never
silent, and an allowed request is not audited unless the profile asks for
it. The default is to deny: what no rule of the profile allows is refused.
