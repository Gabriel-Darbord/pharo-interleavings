# How it works

The library runs the bytecodes of the test itself, one after the other. The
virtual machine of Pharo sees one process only, the one that runs the library. So
nothing but the library decides which process of the test goes on.

Pharo is not changed. The library works on the real objects and the real
methods of the image. `Process>>#terminate`, `Mutex>>#critical:`,
`Exception>>#signal` and all the rest run as this version of Pharo has them.
After each run, every object that it changed is put back.

## What a step is

A *step* is a place where the virtual machine could give the turn to another
process:

- a method or a block begins, except `ensure:` and `ifCurtailed:`;
- a loop goes back to its beginning.

Nothing else is a step. In particular, these are not:

- a message that a primitive answers;
- a method that only answers a variable or a constant;
- arithmetic on small integers;
- `==`, `class`, and the tests and loops that the compiler inlines.

So `x := x + 1` cannot lose an update in Pharo, and `self x: self x + 1` can. The
library finds the second one, and says nothing about the first.

## Who goes on

The library follows the rules of the virtual machine:

- The ready process with the highest priority runs.
- A process keeps its turn until it waits, ends, yields, or until a process of
  higher priority wakes up.
- An interrupted process goes to the end of the line of its priority, as long as
  `processPreemptionYields` is true, which it is in Pharo. This is how two
  processes of the same priority get in each other's way.
- A semaphore wakes the process that has waited longest.
- A process that just got its turn makes at least one step.

At each step, the test can therefore go on in these ways: the process continues,
or it is interrupted and a process of the same priority gets the turn, or the next
delay expires now.

A schedule that Pharo can never make is not tried. `report confirm` checks this
by other means: it makes [real processes](reports.md#confirm-it-with-real-processes)
switch at the same places.

## Which schedules are tried

**First all of them, by their number of switches.** Without any switch, then with
one switch at each possible place, then with two. Most bugs need one or two.
This part ends when all schedules were tried, or after `maxSchedules:`, or after
half of the time limit.

**Then random ones.** Two ways take turns. In the first, each process gets a
random rank, and the one with the highest rank goes on. At a few random steps, the
process that runs gets the lowest rank. This is the method of
[Burckhardt and others](https://doi.org/10.1145/1736020.1736040) (PCT). It finds a
bug that needs few switches also in a long test. In the second, each process that
can go on has the same chance at each step.

## Which schedules are skipped

- A switch is only tried next to a step that another process could notice: it
  read or wrote something that two processes use, or it woke up or stopped a
  process. The library learns what the processes share while it runs. When it finds
  something new, it begins again.
- Two schedules are the same when each read finds the value of the same write,
  and the writes of each variable come in the same order. A run that comes to a
  state where another run was stops there.

`report differentSchedules` counts those that are left. For small programs, this
number was [checked by a program](../benchmarks/README.md#the-count) that shares
nothing with the library.

A process that waits in a loop has no last schedule. It is interrupted in its first
turns only, and the report says so.

## Why it is done this way

Other ways to control processes were compared:

| Way | What it sees | Speed |
| --- | --- | --- |
| `Process>>step`, one bytecode at a time | Each bytecode. Pharo never switches at most of them, so it finds failures that cannot happen. A semaphore still acts on the real processes. | The slowest |
| `Context>>runSimulated:` | The same, for one process only. | Slow |
| Real processes with a gate in some methods | Only the methods that have a gate. The timer can still switch elsewhere. | That of Pharo |
| An interpreter of its own, as here | Each place where Pharo can switch, and each read and write of a variable. | Between them |

The library uses the third way to confirm a failure. [Results](../benchmarks/results.md)
has the times that were measured.
