# In SUnit

Loading the library adds a few messages to `TestCase`.

## One more line

```smalltalk
AccountTest >> testDeposits
	self assertInterleavings: [
		| account |
		account := Account new.
		{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
		self assert: account balance equals: 2 ]
```

The block runs many times, so it has to make its own processes, semaphores and
delays. It fails when it answers false, or in any other way that a
[report](reports.md) knows. `inParallel` runs each block in a process of its own
and waits for all of them. Any other way to start processes works too, such as
`fork`, `forkAt:` or a library.

The text of the failure has a method `testSchedule` to copy. It uses
`assertInterleavings:startingWith:`, which tries the schedule that failed first.
Keep it: when the bug comes back, the test fails at once. When the code has
changed, the test looks for the schedule that is closest.

`assertTermination:then:` terminates a process at each step:
see [Terminated at any step](termination.md).

## A whole test class

Give the class another superclass. Its tests stay as they are, and each one
runs under many schedules with its `setUp` and its `tearDown`:

```smalltalk
InterleavingTestCase << #AccountTest
	slots: { #account };
	package: 'Bank-Tests'
```

A class that already has another superclass gets the same with one method:

```smalltalk
runCase
	^ self runCaseInterleaved
```

Test resources are made once, before the first schedule.

## How long it takes

A test tries schedules for 5 seconds at most, and stops earlier when it has
tried them all. Override this for more or less:

```smalltalk
interleavingExplorer
	^ super interleavingExplorer
		  timeLimit: 30 seconds;
		  maxSwitches: 2;
		  yourself
```

On a slow computer, a time limit covers less. For a test that always tries the
same schedules, set `timeLimit: nil`, `maxSchedules:` and `randomSchedules:`.

The library also makes the usual time limit of SUnit longer for these tests.
