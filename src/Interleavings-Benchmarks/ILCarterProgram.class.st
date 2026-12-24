"
I am `carter01_bad.c`. Two groups of threads share a resource, `l`. The first thread of a group locks it for the group and the last one unlocks it. Both groups protect their counter with the same mutex, `m`. When one group waits for `l` it holds `m`, which the other group needs to give `l` back: a deadlock.

SCTBench has no correct version. Ours has one mutex for each counter.
"
Class {
	#name : 'ILCarterProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'a',
		'b',
		'm',
		'l'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILCarterProgram class >> ownBenchmarks [

	^ { (self benchmark: 'carter01_bad' corrected: 'ours') }
]

{ #category : 'accessing' }
ILCarterProgram >> a [

	^ a
]

{ #category : 'accessing' }
ILCarterProgram >> a: anInteger [

	a := anInteger
]

{ #category : 'accessing' }
ILCarterProgram >> b [

	^ b
]

{ #category : 'accessing' }
ILCarterProgram >> b: anInteger [

	b := anInteger
]

{ #category : 'initialization' }
ILCarterProgram >> initialize [

	super initialize.
	a := b := 0.
	m := ILLock new.
	l := ILLock new
]

{ #category : 'running' }
ILCarterProgram >> run [

	self runWith: m
]

{ #category : 'running' }
ILCarterProgram >> runCorrected [

	self runWith: ILLock new
]

{ #category : 'running' }
ILCarterProgram >> runWith: aMutex [
	"The last two threads do nothing in SCTBench either"

	{
		[ self useA ].
		[ self useBWith: aMutex ].
		[ ].
		[ ] } inParallel
]

{ #category : 'threads' }
ILCarterProgram >> useA [

	m lock.
	self a: self a + 1.
	self a = 1 ifTrue: [ l lock ].
	m unlock.
	m lock.
	self a: self a - 1.
	self a = 0 ifTrue: [ l unlock ].
	m unlock
]

{ #category : 'threads' }
ILCarterProgram >> useBWith: aMutex [

	aMutex lock.
	self b: self b + 1.
	self b = 1 ifTrue: [ l lock ].
	aMutex unlock.
	aMutex lock.
	self b: self b - 1.
	self b = 0 ifTrue: [ l unlock ].
	aMutex unlock
]
