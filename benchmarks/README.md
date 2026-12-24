# Benchmarks

How the library is checked. [Results](results.md) has the numbers of one run.

```smalltalk
Metacello new
	baseline: 'Interleavings';
	repository: 'github://Gabriel-Darbord/pharo-interleavings:main/src';
	load: 'Benchmarks'
```

## The programs

[SCTBench](https://github.com/mc-imperial/sctbench) collects small programs in C and
C++ with a known concurrency bug, to compare tools like this one. `Interleavings-Benchmarks`
has 33 of them, written again in Pharo from the commit `d59ab26d`: the 29 of
`concurrent-software-benchmarks` and the 4 work-stealing queues of `chess` that
`benchmarks/buggy.txt` lists there. It also has the 8 programs of the first group that
have no bug.

SCTBench has a corrected version for some of the programs. For the others there is
one of ours, and the results say which. The class comment of each program says
what the correction is.

A thread is a process, and all have the same priority. A variable that threads share
is read and written by messages, because Pharo switches processes at messages, and C
at any instruction. The comment of `ILProgram` says more.

**wronglock** has a bug that Pharo cannot have as it is written in C. One thread writes a
value and checks it right after, and Pharo has no step between the two. All schedules of
this version were tried, and none fails: see
`ILProgramTest>>#testWrongLockCannotFailWithoutBlock`. The version in the results checks
the value in a block. The call of this block is a step, so this version can fail.

## The comparison

```smalltalk
'results.md' asFileReference writeStreamDo: [ :out | ILComparison writeAllOn: out ]
```

For each program with a bug, this measures:

- how many schedules the library needs, with the settings that everybody gets;
- after how many tries [real processes](../docs/reports.md#confirm-it-with-real-processes)
  fail in the same way;
- whether *random waiting* finds the bug. The program runs again and again with real
  processes, and at each method and block a process goes on, yields, or waits for a
  millisecond;
- whether *plain repetition* finds it. The program runs again and again as it is;
- how many random schedules the library needs without its first part.

Random waiting and plain repetition get the time the library needed, and at least one
second.

For the version without the bug, it measures how much is covered in 10 seconds.

## The count

`count_schedules.py` counts the different schedules and the end states of small
programs. It is written in Python, shares nothing with the library, and goes through
every order in which the threads can run. `ILCountTest` expects the same numbers from
the library.

```sh
python3 benchmarks/count_schedules.py
```

`counts.txt` is what it prints. CI checks that this is still so.

## Replays in a new image

`ILReplayCheck` writes the failures that one image finds to a file. A new image replays
each of them 100 times and compares.

## License of the programs

SCTBench is under the MIT License, Copyright (c) 2021 Imperial College London:

> Permission is hereby granted, free of charge, to any person obtaining a copy of this
> software and associated documentation files (the "Software"), to deal in the Software
> without restriction, including without limitation the rights to use, copy, modify,
> merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
> permit persons to whom the Software is furnished to do so, subject to the following
> conditions:
>
> The above copyright notice and this permission notice shall be included in all copies
> or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
> INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
> PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
> HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF
> CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE
> OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
