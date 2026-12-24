"
I say whether a failure that was found also happens with the real processes of Pharo. The test runs again without simulation. Where the schedule interrupts a process, this process gives its turn to the others.

```smalltalk
report := InterleavingExplorer new check: aBlock.
report confirm isConfirmed
```

The virtual machine can still interrupt the processes somewhere else, so I try several times. Delays take the time they say.
"
Class {
	#name : 'InterleavingConfirmation',
	#superclass : 'Object',
	#instVars : [
		'explorer',
		'block',
		'schedule',
		'expected',
		'failure',
		'tries',
		'obstacle'
	],
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'running' }
InterleavingConfirmation >> checkSafetyOf: aRun [
	"The real processes share the lists of the virtual machine with those of the image"

	aRun isFrozen ifTrue: [ InterleavingLimit signal: 'the virtual machine follows a circle for ever, so Pharo would freeze' ].
	aRun scheduler isTangled ifTrue: [
			InterleavingLimit signal:
				'the test resumes a process that is in a list already. This breaks the lists of the virtual machine, and Pharo could lose its own processes' ]
]

{ #category : 'running' }
InterleavingConfirmation >> confirm [
	"Try until the test fails in the same way, at most maxTries times"

	| recorder |
	[
	recorder := self record.
	(ILGateKeeper gates: recorder usedGates block: block) during: [
		[ self isConfirmed or: [ tries >= self maxTries ] ] whileFalse: [ self tryWith: recorder ] ] ]
		on: InterleavingLimit
		do: [ :limit | obstacle := limit messageText ]
]

{ #category : 'initialization' }
InterleavingConfirmation >> explorer: anExplorer block: aBlock schedule: aSchedule failure: aFailure [
	explorer := anExplorer.
	block := aBlock.
	schedule := aSchedule.
	expected := aFailure
]

{ #category : 'accessing' }
InterleavingConfirmation >> failure [
	"How the test failed the last time it ran with real processes, or nil"

	^ failure
]

{ #category : 'initialization' }
InterleavingConfirmation >> initialize [
	super initialize.
	tries := 0
]

{ #category : 'testing' }
InterleavingConfirmation >> isConfirmed [
	^ failure isNotNil and: [ failure isLike: expected ]
]

{ #category : 'accessing' }
InterleavingConfirmation >> longestDuration [
	"In milliseconds. Real delays do not expire at once"

	^ 60000
]

{ #category : 'accessing' }
InterleavingConfirmation >> maxTries [
	^ 20
]

{ #category : 'accessing' }
InterleavingConfirmation >> obstacle [
	"Why the test could not be run in this way, or nil"

	^ obstacle
]

{ #category : 'printing' }
InterleavingConfirmation >> printOn: aStream [
	| pattern |
	obstacle ifNotNil: [ ^ aStream << 'Not tried: ' << obstacle ].
	pattern := self isConfirmed
		           ifTrue: [ 'Confirmed by real processes, at try {1}: {2}' ]
		           ifFalse: [ 'Not confirmed by real processes in {1} tries' ].
	aStream << (pattern format: {
			 tries.
			 failure })
]

{ #category : 'running' }
InterleavingConfirmation >> record [
	"Follow the schedule once more in the simulation, to see where each process loses its turn"

	| run recorder |
	run := explorer newRunWith: (ILReplay switches: schedule switches).
	recorder := ILRecorder new.
	run
		recordOn: recorder;
		run: block.
	self checkSafetyOf: run.
	recorder duration > self longestDuration ifTrue: [
		InterleavingLimit signal: ('the delays of the test take {1} seconds' format: { (recorder duration // 1000) }) ].
	^ recorder
]

{ #category : 'accessing' }
InterleavingConfirmation >> tries [
	"How many times the test ran with real processes"

	^ tries
]

{ #category : 'running' }
InterleavingConfirmation >> tryWith: aRecorder [
	tries := tries + 1.
	failure := (ILNativeRun plan: aRecorder plan gates: aRecorder gateCount duration: aRecorder duration) run: block
]
