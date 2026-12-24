"
I am `token_ring_bad.c`. Three threads pass a number on, each in one atomic step, and a fourth expects the three copies to be equal when all are done. They are only if the threads run in their order.

SCTBench has no correct version. In ours, each thread waits for the one before.
"
Class {
	#name : 'ILTokenRingProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'x1',
		'x2',
		'x3',
		'flag1',
		'flag2',
		'flag3',
		'atomic',
		'first',
		'second'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILTokenRingProgram class >> ownBenchmarks [

	^ { (self benchmark: 'token_ring_bad' corrected: 'ours') }
]

{ #category : 'threads' }
ILTokenRingProgram >> check [

	atomic lock.
	(self flag1 and: [ self flag2 and: [ self flag3 ] ]) ifTrue: [ self assert: (self x1 = self x2 and: [ self x2 = self x3 ]) ].
	atomic unlock
]

{ #category : 'accessing' }
ILTokenRingProgram >> flag1 [

	^ flag1
]

{ #category : 'accessing' }
ILTokenRingProgram >> flag1: aBoolean [

	flag1 := aBoolean
]

{ #category : 'accessing' }
ILTokenRingProgram >> flag2 [

	^ flag2
]

{ #category : 'accessing' }
ILTokenRingProgram >> flag2: aBoolean [

	flag2 := aBoolean
]

{ #category : 'accessing' }
ILTokenRingProgram >> flag3 [

	^ flag3
]

{ #category : 'accessing' }
ILTokenRingProgram >> flag3: aBoolean [

	flag3 := aBoolean
]

{ #category : 'initialization' }
ILTokenRingProgram >> initialize [

	super initialize.
	x1 := x3 := 1.
	x2 := 2.
	flag1 := flag2 := flag3 := false.
	atomic := ILLock new.
	first := Semaphore new.
	second := Semaphore new
]

{ #category : 'threads' }
ILTokenRingProgram >> pass1 [

	atomic lock.
	self x1: self x3 + 1 \\ 4.
	self flag1: true.
	atomic unlock
]

{ #category : 'threads' }
ILTokenRingProgram >> pass2 [

	atomic lock.
	self x2: self x1.
	self flag2: true.
	atomic unlock
]

{ #category : 'threads' }
ILTokenRingProgram >> pass3 [

	atomic lock.
	self x3: self x2.
	self flag3: true.
	atomic unlock
]

{ #category : 'running' }
ILTokenRingProgram >> run [

	self fork: {
			[ self pass1 ].
			[ self pass2 ].
			[ self pass3 ].
			[ self check ] }
]

{ #category : 'running' }
ILTokenRingProgram >> runCorrected [

	self fork: {
			[
				self pass1.
				first signal ].
			[
				first wait.
				self pass2.
				second signal ].
			[
				second wait.
				self pass3 ].
			[ self check ] }
]

{ #category : 'accessing' }
ILTokenRingProgram >> x1 [

	^ x1
]

{ #category : 'accessing' }
ILTokenRingProgram >> x1: anInteger [

	x1 := anInteger
]

{ #category : 'accessing' }
ILTokenRingProgram >> x2 [

	^ x2
]

{ #category : 'accessing' }
ILTokenRingProgram >> x2: anInteger [

	x2 := anInteger
]

{ #category : 'accessing' }
ILTokenRingProgram >> x3 [

	^ x3
]

{ #category : 'accessing' }
ILTokenRingProgram >> x3: anInteger [

	x3 := anInteger
]
