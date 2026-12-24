"
I run a test once, with real processes. A few methods have a gate in them, a message to me, which makes a process give its turn away where it did in the simulation.

The process that runs me waits with a higher priority, and looks at how the others end. Processes that do not belong to the test go through the gates as if there were none.

The virtual machine may still interrupt a process anywhere else, for the timer or for another process of the image. Then the run goes another way, and has to be tried again.
"
Class {
	#name : 'ILNativeRun',
	#superclass : 'Object',
	#instVars : [
		'tracks',
		'processes',
		'size',
		'plan',
		'gateCount',
		'done',
		'failure',
		'result',
		'hasEnded',
		'duration',
		'start'
	],
	#classVars : [
		'Current'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'gates' }
ILNativeRun class >> adopt: aProcess [
	"The code under test makes a process. The first one that a process makes is its child number 1, as in the simulation"

	Current ifNotNil: [ :run | run adopt: aProcess ].
	^ aProcess
]

{ #category : 'gates' }
ILNativeRun class >> at: aNumber [
	"The active process comes by this gate"

	Current ifNotNil: [ :run | run at: aNumber ]
]

{ #category : 'instance creation' }
ILNativeRun class >> plan: aDictionary gates: anInteger duration: milliseconds [
	^ self new
		  plan: aDictionary gates: anInteger duration: milliseconds;
		  yourself
]

{ #category : 'gates' }
ILNativeRun class >> trap: anException [
	"Answer whether the exception was signalled by the test. Then Pharo must not open a debugger"

	^ Current
		  ifNil: [ false ]
		  ifNotNil: [ :run | run trap: anException ]
]

{ #category : 'gates' }
ILNativeRun >> adopt: aProcess [
	(self trackOf: thisProcess) ifNotNil: [ :creator | self register: aProcess label: creator newChildLabel ]
]

{ #category : 'gates' }
ILNativeRun >> at: aNumber [
	(self trackOf: thisProcess) ifNotNil: [ :track | track comeBy: aNumber in: self ]
]

{ #category : 'running' }
ILNativeRun >> findFailure [
	| left |
	hasEnded ifFalse: [ ^ InterleavingFailure kind: #deadlock text: 'No process can go on' process: nil place: nil ].
	result == false ifTrue: [ ^ InterleavingFailure kind: #assertion text: 'The block answered false' process: 'main' place: nil ].
	left := self tracks select: [ :each | each isLeft ].
	left ifEmpty: [ ^ nil ].
	^ InterleavingFailure
		  kind: #leftBehind
		  text: 'The test is over, and a process it started still waits'
		  process: left first label
		  place: nil
]

{ #category : 'initialization' }
ILNativeRun >> initialize [
	super initialize.
	processes := Array new: 1000.
	tracks := Array new: 1000.
	size := 0.
	hasEnded := false.
	done := Semaphore new
]

{ #category : 'testing' }
ILNativeRun >> isOver [
	failure ifNotNil: [ ^ true ].
	(hasEnded and: [ result == false ]) ifTrue: [ ^ true ].
	^ self tracks allSatisfy: [ :each | each isWaiting or: [ each hasEnded ] ]
]

{ #category : 'initialization' }
ILNativeRun >> plan: aDictionary gates: anInteger duration: milliseconds [
	plan := aDictionary.
	gateCount := anInteger.
	duration := milliseconds
]

{ #category : 'processes' }
ILNativeRun >> register: aProcess label: aString [
	"Those that come after the first thousand are not held up"

	size = processes size ifTrue: [ ^ self ].
	tracks at: size + 1 put: (ILTrack
			 label: aString
			 process: aProcess
			 passages: (plan at: aString ifAbsent: [ #(  ) ])
			 gates: gateCount).
	processes at: size + 1 put: aProcess.
	size := size + 1
]

{ #category : 'running' }
ILNativeRun >> run: aBlock [
	"Answer an InterleavingFailure, or nil"

	| process priority |
	priority := thisProcess priority.
	DefaultExecutionEnvironment beActiveDuring: [ process := [ self runMain: aBlock ] newProcess ].
	process name: 'main'.
	self register: process label: 'main'.
	[
	thisProcess priority: priority + 1.
	Current := self.
	start := Time microsecondClockValue.
	process resume.
	self waitForEnd ] ensure: [
		Current := nil.
		self stopAll.
		thisProcess priority: priority ].
	^ failure
]

{ #category : 'running' }
ILNativeRun >> runMain: aBlock [
	result := aBlock value.
	hasEnded := true.
	done signal
]

{ #category : 'running' }
ILNativeRun >> stopAll [
	"The processes are not terminated, because their `ensure:` blocks could wait for each other. Nobody knows them any more once they are suspended"

	self tracks do: [ :each | each hasEnded ifFalse: [ each process suspend ] ]
]

{ #category : 'processes' }
ILNativeRun >> trackOf: aProcess [
	"Or nil, when it is no process of the test"

	1 to: size do: [ :index | (processes at: index) == aProcess ifTrue: [ ^ tracks at: index ] ].
	^ nil
]

{ #category : 'processes' }
ILNativeRun >> tracks [
	^ tracks first: size
]

{ #category : 'gates' }
ILNativeRun >> trap: anException [
	(self trackOf: thisProcess) ifNil: [ ^ false ].
	(anException isKindOf: SystemNotification) ifTrue: [ ^ true ].
	failure ifNil: [ failure := InterleavingFailure ofException: anException process: thisProcess name ].
	done signal.
	thisProcess suspend.
	^ true
]

{ #category : 'running' }
ILNativeRun >> waitForEnd [

	done waitTimeoutMilliseconds: duration + 100.
	[ self isOver ] whileFalse: [
			Time microsecondClockValue - start > (duration + 2000 * 1000) ifTrue: [
					^ failure := InterleavingFailure
						             kind: #endless
						             text: 'The processes still run'
						             process: nil
						             place: nil ].
			(Delay forMilliseconds: 1) wait ].
	failure ifNil: [ failure := self findFailure ]
]

{ #category : 'gates' }
ILNativeRun >> waitUntil: milliseconds [
	"The process keeps its turn while time goes by, a little longer than in the simulation"

	[ Time microsecondClockValue - start > (milliseconds + 10 * 1000) ] whileFalse
]

{ #category : 'gates' }
ILNativeRun >> waitUntilAwake: labels [
	"The process keeps its turn until the timer interrupts it and wakes the others. It gives up when this takes much longer than in the simulation"

	| sleepers stands |
	sleepers := self tracks select: [ :each | labels includes: each label ].
	stands := sleepers collect: [ :each | each stand ].
	[
		((1 to: sleepers size) allSatisfy: [ :each | (sleepers at: each) hasMovedFrom: (stands at: each) ]) or: [
			Time microsecondClockValue - start > (duration + 200 * 1000) ] ] whileFalse
]
