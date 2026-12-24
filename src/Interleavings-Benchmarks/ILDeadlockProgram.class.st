"
I am `deadlock01_bad.c`. Two threads lock two mutexes in opposite order, and can wait for each other.

SCTBench has no correct version. Ours locks them in the same order.
"
Class {
	#name : 'ILDeadlockProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'counter',
		'a',
		'b'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILDeadlockProgram class >> ownBenchmarks [

	^ { (self benchmark: 'deadlock01_bad' corrected: 'ours') }
]

{ #category : 'threads' }
ILDeadlockProgram >> add: anInteger locking: aMutex then: anotherMutex [

	aMutex lock.
	anotherMutex lock.
	self counter: self counter + anInteger.
	anotherMutex unlock.
	aMutex unlock
]

{ #category : 'accessing' }
ILDeadlockProgram >> counter [

	^ counter
]

{ #category : 'accessing' }
ILDeadlockProgram >> counter: anInteger [

	counter := anInteger
]

{ #category : 'initialization' }
ILDeadlockProgram >> initialize [

	super initialize.
	counter := 1.
	a := ILLock new.
	b := ILLock new
]

{ #category : 'running' }
ILDeadlockProgram >> run [

	{
		[ self add: 1 locking: a then: b ].
		[ self add: -1 locking: b then: a ] } inParallel
]

{ #category : 'running' }
ILDeadlockProgram >> runCorrected [

	{
		[ self add: 1 locking: a then: b ].
		[ self add: -1 locking: a then: b ] } inParallel
]
