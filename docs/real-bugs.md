# Real bugs

## In three libraries

These bugs were in published libraries, and were corrected later. The tests in the
package `Interleavings-RealBugs` say what must always hold, and nothing of the
bugs. Each one fails with the commit before the correction, and passes with the
correction.

| Library | Before | Correction | Test | What was wrong |
| --- | --- | --- | --- | --- |
| [grpc-pharo](https://github.com/Gabriel-Darbord/grpc-pharo) | `9f0f335d560a49a2b74b41440500d110bd97007d` | `46cdc4a7822a79a9d8957a2fb76eb4057f9f0d1d` | `ILGRPCTest` | A deadline around a `Mutex` lets a second process in. |
| [pharo-wasmtime](https://github.com/Gabriel-Darbord/pharo-wasmtime) | `5674bcca4ecbdfba84e521895b5b285826d92d94` | `2dceaa393989c71b7c8c4766b5e1f896619ef0ba` | `ILWasmtimeTest` | `isTerminated` answers true about a living process, and a second worker starts. |
| [pharo-onnxruntime](https://github.com/Gabriel-Darbord/pharo-onnxruntime) | `fe5ec0c322b31bd3bf81f616c8a101b0f348f9e5` | `dd61c6b6d3d5b31aab2b9351f705256f76b4d648` | `ILONNXRuntimeTest>>#testProcessThatAsksIsTerminated` | A process is terminated while it asks for a run. The run uses the model after its release, or the model is never released. |
| pharo-onnxruntime | the same | the same | `ILONNXRuntimeTest>>#testProcessThatReadsIsTerminated` | The process that reads the answers is terminated. Others wait for ever, or outputs are never released. |

pharo-onnxruntime calls a C library, which the library cannot follow. An
`ILNativeStandIn` takes its place, and keeps a book of what is alive. The other
two tests use no stand-in, because the code they run calls no C.

To see it, get one version of a library. Some of these commits are on no branch, so
fetch them by their names:

```sh
git clone https://github.com/Gabriel-Darbord/grpc-pharo
cd grpc-pharo
git fetch origin 9f0f335d560a49a2b74b41440500d110bd97007d
git checkout 9f0f335d560a49a2b74b41440500d110bd97007d
```

Load it in a new image, and then the tests:

```smalltalk
[ Metacello new
	baseline: 'GRPC';
	repository: 'tonel:///path/to/grpc-pharo/src';
	load: 'core'.
Metacello new
	baseline: 'Interleavings';
	repository: 'github://Gabriel-Darbord/pharo-interleavings:main/src';
	load: 'RealBugs' ] on: MCMergeOrLoadWarning do: [ :warning | warning load ]
```

The baselines of the others are `Wasmtime` and `ONNXRuntime`, and their group is
`Core`. Then run `ILGRPCTest`, `ILWasmtimeTest` or `ILONNXRuntimeTest`. A test whose
library is not loaded is skipped.

## In Pharo

These were found in Pharo 14 while the library was made. Each script fails, and
`report confirm` makes it fail with real processes too.

### `critical:` can stay locked

The deadline expires just as `critical:` lets go of the lock. The lock is never
free again. The same happens with `Semaphore forMutualExclusion`.

```smalltalk
InterleavingExplorer new check: [
	| lock |
	lock := Mutex new.
	[ lock critical: [ 3 + 4 ] ] valueWithin: 5 milliSeconds onTimeout: [ ].
	([ lock critical: [ #free ] ]
		 valueWithin: 1 second
		 onTimeout: [ #locked ]) = #free ]
```

### `critical:` can let two processes in

A deadline expires in a process that waits for the lock. It gives back a turn that
it never had. The same happens with a `Semaphore`.

```smalltalk
InterleavingExplorer new check: [
	| lock inside most |
	lock := Mutex new.
	inside := most := 0.
	((1 to: 3) collect: [ :each |
		 [ [ lock critical: [
				 inside := inside + 1.
				 most := most max: inside.
				 Processor yield.
				 inside := inside - 1 ] ]
			 valueWithin: 5 milliSeconds
			 onTimeout: [ ] ] ]) inParallel.
	most = 1 ]
```

### The block of `ensure:` can be skipped

The exception of the deadline arrives just as the block begins.

```smalltalk
InterleavingExplorer new check: [
	| done |
	done := false.
	[ [ 3 + 4 ] ensure: [ done := true ] ] valueWithin: 5 milliSeconds onTimeout: [ ].
	done ]
```

### `isTerminated` can be true about a living process

The process that asks is interrupted in the middle of the question, and the other
one goes on meanwhile.

```smalltalk
InterleavingExplorer new check: [
	| process go wrong |
	go := Semaphore new.
	process := [ 1 milliSecond wait. go wait ] forkAt: Processor activePriority + 1.
	Processor yield.
	wrong := process isTerminated.
	go signal.
	wrong not ]
```

### `AtomicSharedQueue` can forget to wake a reader

`next` finds the queue empty, and then takes back all signals. An element that came
in between is in the queue, but its signal is lost, and `next` waits.

```smalltalk
InterleavingExplorer new check: [
	| queue |
	queue := AtomicSharedQueue new.
	{ [ queue nextPut: 1. queue nextPut: 2 ]. [ queue next. queue next ] } inParallel.
	true ]
```

TaskIt uses this queue for its workers, so a task may stay in the queue until the
next one comes:

```smalltalk
InterleavingExplorer new check: [
	| worker done |
	done := Semaphore new.
	worker := TKTWorker new.
	worker start.
	2 timesRepeat: [ worker schedule: [ done signal ] ].
	done wait; wait.
	worker stop.
	true ]
```
