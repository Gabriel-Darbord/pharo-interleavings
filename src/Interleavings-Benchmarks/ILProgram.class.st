"
I am a small program with a known concurrency bug, written again in Pharo from the C or C++ of SCTBench:

	https://github.com/mc-imperial/sctbench at commit d59ab26d, MIT License, Copyright (c) 2021 Imperial College London

SCTBench collects such programs to compare tools for concurrency testing. I follow them as closely as Pharo allows:
- a thread is a process, and all have the same priority;
- a `pthread_mutex_t` is an `ILLock`, and a `pthread_cond_t` an `ILCondition`;
- a variable that threads share is read and written by messages. Pharo does not switch processes inside `x := x + 1`, but it does in `self x: self x + 1`, as C does in `x++`;
- `assert()` is `assert:`.

`run` is the program with its bug, `runCorrected` the one without. My class answers what there is to run:

```smalltalk
| benchmark |
benchmark := ILProgram benchmarkNamed: 'account_bad'.
InterleavingExplorer new check: benchmark test.
InterleavingExplorer new check: benchmark correctedTest
```

After `noteFailures`, an assertion that fails only sets the variable `failed`, and the program goes on to its end. This is for counting schedules.
"
Class {
	#name : 'ILProgram',
	#superclass : 'Object',
	#instVars : [
		'notesFailures',
		'failed'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'private' }
ILProgram class >> benchmark: aString corrected: anotherString [

	^ self benchmark: aString corrected: anotherString new: [ self new ]
]

{ #category : 'private' }
ILProgram class >> benchmark: aString corrected: anotherString new: aBlock [

	^ ILBenchmark name: aString maker: aBlock correction: anotherString
]

{ #category : 'accessing' }
ILProgram class >> benchmarkNamed: aString [

	^ self benchmarks detect: [ :each | each name = aString ]
]

{ #category : 'accessing' }
ILProgram class >> benchmarks [
	"All programs, in the order of their names"

	^ (self allSubclasses flatCollect: [ :each | each ownBenchmarks ]) sorted: [ :a :b | a name <= b name ]
]

{ #category : 'testing' }
ILProgram class >> isAbstract [

	^ self == ILProgram
]

{ #category : 'accessing' }
ILProgram class >> ownBenchmarks [
	"The programs of SCTBench that I am"

	^ #(  )
]

{ #category : 'asserting' }
ILProgram >> assert: aBoolean [

	notesFailures ifFalse: [ ^ super assert: aBoolean ].
	aBoolean ifFalse: [ failed := true ]
]

{ #category : 'accessing' }
ILProgram >> endState [
	"The values of my variables, without the locks and what else is no value"

	^ self class allSlots
		  collect: [ :each | each read: self ]
		  thenSelect: [ :each | each isNumber or: [ each == true or: [ each == false ] ] ]
]

{ #category : 'running' }
ILProgram >> fork: blocks [
	"Main does not wait for these threads"

	notesFailures
		ifTrue: [ blocks inParallel ]
		ifFalse: [ blocks do: [ :each | each fork ] ]
]

{ #category : 'testing' }
ILProgram >> hasBug [

	^ true
]

{ #category : 'initialization' }
ILProgram >> initialize [

	super initialize.
	notesFailures := failed := false
]

{ #category : 'initialization' }
ILProgram >> noteFailures [
	"An assertion that fails only sets a variable. Main then waits for all threads, also where it does not in SCTBench"

	notesFailures := true
]

{ #category : 'running' }
ILProgram >> run [
	"The program as it is in SCTBench, with its bug"

	self subclassResponsibility
]

{ #category : 'running' }
ILProgram >> runCorrected [
	"The program without its bug"

	self subclassResponsibility
]
