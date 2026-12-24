# Interleavings

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-interleavings/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-interleavings/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Interleavings finds races and deadlocks in Pharo code.

It runs a test again and again. Each time, it decides which process goes on at
each step, so that every run takes another order. When the test fails, you get:

- the shortest order it can find that makes the test fail, called a *schedule*;
- what each process read and wrote there, line by line;
- a test to keep, which tries this schedule first;
- the debugger, just before the step that breaks the test.

It also finds a process that waits for ever, one that never gets its turn, one
that the test leaves behind, and what goes wrong when a process is terminated
at any of its steps.

## Load it

```smalltalk
Metacello new
	baseline: 'Interleavings';
	repository: 'github://Gabriel-Darbord/pharo-interleavings:main/src';
	load
```

## An example

Two processes add 1 to the same number:

```smalltalk
InterleavingExplorer new check: [
	| count |
	count := ValueHolder new contents: 0; yourself.
	{ [ count contents: count contents + 1 ].
	  [ count contents: count contents + 1 ] } inParallel.
	count contents = 2 ]
```

Print the result. A part of it:

```
The block answered false

process 1
    [] in UndefinedObject>>#DoIt, line 5: count contents
        reads contents of a ValueHolder: 0
    IS INTERRUPTED before ValueHolder>>#contents:, line 2: contents := newContents
process 2
    [] in UndefinedObject>>#DoIt, line 5: count contents
        reads contents of a ValueHolder: 0
    ValueHolder>>#contents:, line 2: contents := newContents
        writes contents of a ValueHolder: 1
    ends
process 1
    ValueHolder>>#contents:, line 2: contents := newContents
        writes contents of a ValueHolder: 1
    ends
```

With a `Mutex` around each block, the answer is `No failure in all schedules`.
When there are too many schedules to try them all, the answer says which ones
were tried, such as `all schedules with at most 2 switches and 5000 random
schedules with seed 1`.

A test of SUnit needs one more line, or another superclass:

```smalltalk
testDeposits
	self assertInterleavings: [
		| account |
		account := Account new.
		{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
		account balance = 2 ]
```

## What it does not cover

- **What happens outside the image**: files, sockets, calls to C. A test that
  does this ends with an `InterleavingLimit`, which names the method. It never
  ends with "no failure".
- **The other processes of the image.** The test has to start all the processes
  it needs. One that waits for the process of the windows sees a deadlock.
- **Real time.** A delay takes no time, and a deadline may expire at any moment.
- **A proof**, unless the report says `all schedules`.
- **A test with much work in it.** A run is much slower than the same code in
  Pharo, and there are many runs.

[Limits](docs/limits.md) says more, and what to do.

## Documentation

- [Reading a report](docs/reports.md): the failures, the schedule, how to play
  it again, debug it, and confirm it with real processes
- [In SUnit](docs/sunit.md): the messages, the test class, the time limit
- [Terminated at any step](docs/termination.md)
- [This or a stress test](docs/stress-tests.md): how to choose
- [How it works](docs/how-it-works.md): what a step is, what Pharo really does,
  how the schedules are chosen
- [Limits](docs/limits.md)
- [Real bugs](docs/real-bugs.md): what it finds in three libraries and in Pharo
- [Benchmarks](benchmarks/README.md): the programs of SCTBench, and how the
  library is checked
- [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE). The programs in the package `Interleavings-Benchmarks` are
written after those of [SCTBench](https://github.com/mc-imperial/sctbench), MIT
License, Copyright (c) 2021 Imperial College London:
see [Benchmarks](benchmarks/README.md).
