"
I am `wronglock_bad.c` and `wronglock_3_bad.c`. One thread adds 1 to a value under a lock and checks the sum. The others add 1 as well, but under another lock.

Pharo cannot have this bug as it is written in C. Processes switch only where a method or a block begins, and there is no such place between the write of the value and the read that checks it. `runWithoutBlock` is this version. To have the bug, `run` checks the sum in a block, so that there is a call between the two.

SCTBench has no correct version. In ours, all use the same lock.
"
Class {
	#name : 'ILWrongLockProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'ones',
		'others',
		'value',
		'dataLock',
		'thisLock'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILWrongLockProgram class >> ownBenchmarks [

	^ {
		  (self benchmark: 'wronglock_bad' corrected: 'ours' new: [ self new ones: 1 others: 7 ]).
		  (self benchmark: 'wronglock_3_bad' corrected: 'ours' new: [ self new ones: 1 others: 3 ]) }
]

{ #category : 'threads' }
ILWrongLockProgram >> addAndCheck [
	"As it is in SCTBench: nothing between the write and the read can switch processes"

	| before |
	dataLock lock.
	before := self value.
	self value: self value + 1.
	self assert: self value = (before + 1).
	dataLock unlock
]

{ #category : 'threads' }
ILWrongLockProgram >> addAndCheck: aBlock [
	"aBlock is a call between the write and the read, where Pharo can switch processes"

	| before |
	dataLock lock.
	before := self value.
	self value: self value + 1.
	aBlock value: before.
	dataLock unlock
]

{ #category : 'threads' }
ILWrongLockProgram >> addWith: aLock [

	aLock lock.
	self value: self value + 1.
	aLock unlock
]

{ #category : 'initialization' }
ILWrongLockProgram >> ones: anInteger others: anotherInteger [

	ones := anInteger.
	others := anotherInteger.
	value := 0.
	dataLock := ILLock new.
	thisLock := ILLock new
]

{ #category : 'running' }
ILWrongLockProgram >> run [

	self runWith: thisLock
]

{ #category : 'running' }
ILWrongLockProgram >> runChecking: aBlock with: aLock [

	((Array new: ones withAll: [ self addAndCheck: aBlock ]) , (Array new: others withAll: [ self addWith: aLock ])) inParallel
]

{ #category : 'running' }
ILWrongLockProgram >> runCorrected [

	self runWith: dataLock
]

{ #category : 'running' }
ILWrongLockProgram >> runWith: aLock [

	self runChecking: [ :before | self assert: self value = (before + 1) ] with: aLock
]

{ #category : 'running' }
ILWrongLockProgram >> runWithoutBlock [
	"The program as it is in SCTBench. Pharo never switches processes between the assignment in `value:` and the next reading of the value, nor between the first two readings, so this cannot fail"

	((Array new: ones withAll: [ self addAndCheck ]) , (Array new: others withAll: [ self addWith: thisLock ])) inParallel
]

{ #category : 'accessing' }
ILWrongLockProgram >> value [

	^ value
]

{ #category : 'accessing' }
ILWrongLockProgram >> value: anInteger [

	value := anInteger
]
