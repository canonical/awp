The security module framework
=============================

A security module is called at every mediation point the framework
defines. The framework passes the subject and the object, and the module
answers allow or deny. A module that is not loaded answers nothing, and the
default of the framework then applies.

Mediation points
----------------

The framework calls each loaded module in a fixed order at every mediation
point: opening a file, executing a program, sending a signal, changing the
credentials of a process. Each module answers with its own decision, and the
framework denies the request when any module denies it. A module cannot
override the answer of another, and it cannot skip a mediation point that
the framework defines.

Stacking
--------

Several modules may be loaded at once. Each keeps its own state on the
objects it mediates, in a blob of its own that the framework reserves, and
no module reads the blob of another.
