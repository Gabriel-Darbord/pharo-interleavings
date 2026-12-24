# Reading a report

`check:` answers an `InterleavingReport`. Print it, or ask it.

```smalltalk
report := InterleavingExplorer new check: aBlock.
report hasFailed.
report failure.     "an InterleavingFailure: its kind and its text"
report schedule.    "the shortest schedule found that fails"
report story.       "what each process does under it"
report coverage.    "what was tried"
```

## The kinds of failures

| `failure kind` | What happened |
| --- | --- |
| `#assertion` | The block answered false, or an assertion failed. |
| `#error` | Nothing handled an exception, in any of the processes. |
| `#deadlock` | The test itself waits, and nobody is left to wake it up. |
| `#endless` | The run did not end. A process loops, or never gets its turn. |
| `#leftBehind` | The test is over, and a process it started waits for ever. |

`allowProcessesLeftBehind` turns the last one off, for code that keeps a process
on purpose. A deadlock says who waits for whom:

```
Deadlock: no process can go on
- process 1 waits for a mutex that process 2 holds, in ..., called from ..., line 4: b critical: [ ]
- process 2 waits for a mutex that process 1 holds, in ..., called from ..., line 4: a critical: [ ]
```

`maxSteps:` says after how many steps a run counts as endless. A step is a place
where Pharo can switch processes.

## The story

The story has one paragraph for each turn of a process. It shows the lines of
the code under test, and below them what the process read and wrote there that
another process uses too. `IS INTERRUPTED before` marks the switches that make
the schedule. All other switches follow from the rules of Pharo: a process
waits, ends, or wakes up another one that is more urgent.

`A delay is over` marks a delay that expires.

## What was tried

- `all schedules`: there is no other one that could end in another way.
- `all schedules with at most 2 switches`: the bugs that need three
  interruptions are not excluded.
- `5000 random schedules with seed 1`: nothing is excluded, but the chance to
  find a bug is much better than with the scheduler of Pharo.

A note is added when a process waits in a loop: its later turns were not
interrupted, because there is no end to them.

These messages of the explorer change what is tried: `maxSwitches:`,
`maxSchedules:`, `randomSchedules:`, `seed:` and `timeLimit:`.
`goOnAfterFailures` tries everything also after a failure, and `report outcomes`
then says how often each end came.

The same seed gives the same schedules. The time limit can cut them short, so
give `timeLimit: nil` when two runs must try the same number.

## A schedule

A schedule prints as an expression that makes it again:

```smalltalk
InterleavingSchedule fromArray: #( #( '1' 3 '2' 'ValueHolder>>#contents:' ) )
```

There is one array for each interruption: the process, how many steps it had
made, the process that got its turn, and the method that was about to begin. The
test itself is `main`, the processes it starts are `1`, `2` and so on, and those
that `2` starts are `2.1`, `2.2`. When a delay expires, the third element is
`time`.

## Play it again

```smalltalk
report replay.
(InterleavingExplorer new replay: aSchedule of: aBlock) failure
```

A schedule belongs to one version of the code, and of Pharo. With another one,
`replay:of:` signals an `InterleavingMismatch` instead of running something
else. `check:startingWith:` is not so strict: it begins with the schedule that
is closest to the old one, and then tries the others. The test in the report uses it.

## Debug it

```smalltalk
report debug
```

The debugger opens on the process that fails, just before the step that breaks
the test. The objects are as they are at this moment. What the run changed is
put back when the debugger is closed.

## Confirm it with real processes

```smalltalk
report confirm
```

This runs the test in Pharo itself, without simulation. The methods where the
schedule interrupts a process get a gate, at which the process gives its turn
away. Their original versions are put back afterwards, whatever happens. The
answer says whether the test failed in the same way, and after how many tries.
Several tries can be needed, because Pharo can also switch at other places.

- **The test really runs, and nothing is put back.** It may leave a lock taken
  in a class variable, or close something for good.
- Delays take their time. A schedule whose delays last more than a minute is
  refused.
- Other processes of the image take part. So a deadlock that they would
  resolve is not confirmed.
- A test that breaks the lists of processes, or that would freeze Pharo, is
  refused. See [the limits](limits.md#tests-that-would-freeze-pharo).
- A gate adds a context to the process that waits at it. When another process
  looks at these contexts, for example with `isTerminated` or `terminate`, it can
  see something else than in the simulation. Such a failure may not be confirmed.
