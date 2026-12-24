# Terminated at any step

Pharo can terminate a process between any two messages. A deadline does the
same: `valueWithin:onTimeout:` signals an exception in the process from outside.
Few tests check what is left then.

```smalltalk
| door |
door := ValueHolder new.
InterleavingExplorer new
	checkTermination: [
		door contents: #open.
		3 factorial.
		[ 10 factorial ] ensure: [ door contents: #closed ] ]
	then: [ door contents ~= #open ]
```

This runs the first block in a process, terminates the process at its first
step, and evaluates the second block. Then it does the same at the second step,
and so on until the block has no more steps. The example fails: when the process
is terminated before `ensure:` begins, the door stays open.

`door` keeps nothing between two runs, because each run is put back.

In SUnit:

```smalltalk
self assertTermination: [ aBlock ] then: [ anotherBlock ]
```

By default the only switch is the one that terminates the process. With
`maxSwitches: 2`, one more interruption is tried in each run, for example in the
process that terminates.

To check a deadline, use it in a normal test. Time goes by at any step, so the
deadline expires at each of them:

```smalltalk
InterleavingExplorer new check: [
	| lock |
	lock := Mutex new.
	[ lock critical: [ 3 + 4 ] ] valueWithin: 5 milliSeconds onTimeout: [ ].
	([ lock critical: [ #free ] ]
		 valueWithin: 1 second
		 onTimeout: [ #locked ]) = #free ]
```

This one fails too, and the bug is in Pharo: see [Real bugs](real-bugs.md).
