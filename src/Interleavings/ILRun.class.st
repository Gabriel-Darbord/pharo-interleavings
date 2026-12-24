"
I run a test once, under the schedule my strategy chooses, and say how it ended.

I make a process for the test, let an `ILMachine` run it with all the processes it starts, until nothing can go on any more, and then put back what they wrote.

```smalltalk
(ILRun library: ILLibrary new strategy: ILStrategy new)
	run: [ | done | done := Semaphore new. [ done signal ] fork. done wait. 3 + 4 ];
	result
```
"
Class {
	#name : 'ILRun',
	#superclass : 'Object',
	#instVars : [
		'library',
		'strategy',
		'machine',
		'scheduler',
		'log',
		'changes',
		'main',
		'result',
		'failure',
		'allowsLeftBehind',
		'alarm',
		'observer',
		'outcome'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'instance creation' }
ILRun class >> library: aLibrary strategy: aStrategy [
	^ self new
		  library: aLibrary strategy: aStrategy;
		  yourself
]

{ #category : 'accessing' }
ILRun >> alarm: anInteger [
	"How many places where processes can switch the run may go through before it counts as one that never ends"

	alarm := anInteger
]

{ #category : 'accessing' }
ILRun >> allowsLeftBehind: aBoolean [
	allowsLeftBehind := aBoolean
]

{ #category : 'running' }
ILRun >> conclude [
	"This looks at the objects of the run, so it has to happen before they are put back"

	result := result at: 1.
	failure := self findFailure.
	scheduler cutShort ifTrue: [ ^ self ].
	outcome := failure
		           ifNil: [ result printStringLimitedTo: 100 ]
		           ifNotNil: [ failure text lines first ].
	strategy finish: scheduler
]

{ #category : 'concluding' }
ILRun >> deadlockFailure [
	^ self failure: #deadlock text: 'Deadlock: no process can go on' processes: self leftProcesses
]

{ #category : 'concluding' }
ILRun >> describeActiveOn: aStream [
	aStream
		lf;
		<< '- ';
		<< scheduler active name;
		<< ' runs, in '.
	(ILFrame framesOf: machine suspendContext) do: [ :each | aStream << each description ] separatedBy: [ aStream << ', called from ' ]
]

{ #category : 'concluding' }
ILRun >> endlessFailure [
	^ self
		  failure: #endless
		  text: ('The run did not end after {1} steps' format: { alarm })
		  processes: (self leftProcesses reject: [ :each | each == scheduler active ])
]

{ #category : 'accessing' }
ILRun >> failure [
	"An InterleavingFailure, or nil"

	^ failure
]

{ #category : 'concluding' }
ILRun >> failure: aSymbol text: aString processes: processes [
	| text |
	text := String streamContents: [ :stream |
		        stream << aString.
		        aSymbol = #endless ifTrue: [ self describeActiveOn: stream ].
		        processes do: [ :each |
				        stream
					        lf;
					        << '- ';
					        << each name.
				        (ILWait of: each in: self) describeOn: stream ] ].
	^ InterleavingFailure
		  kind: aSymbol
		  text: text
		  process: (processes
				   ifEmpty: [ scheduler active name ]
				   ifNotEmpty: [ processes first name ])
		  place: nil
]

{ #category : 'concluding' }
ILRun >> failureOf: anException [
	| isAssertion description context |
	isAssertion := (anException isKindOf: AssertionFailure) or: [ anException isKindOf: TestResult failure ].
	description := isAssertion
		               ifTrue: [ 'An assertion failed: ' , (anException messageText ifNil: [ '' ]) asString ]
		               ifFalse: [ 'Nothing handled ' , anException description ].
	context := anException signalerContext.
	^ InterleavingFailure
		  kind: (isAssertion
				   ifTrue: [ #assertion ]
				   ifFalse: [ #error ])
		  text: description
		  process: scheduler active name
		  place: (context ifNotNil: [ (ILFrame framesOf: context) last place ])
]

{ #category : 'concluding' }
ILRun >> findFailure [
	machine error ifNotNil: [ :exception | ^ self failureOf: exception ].
	scheduler cutShort ifTrue: [ ^ nil ].
	machine isExhausted ifTrue: [ ^ self endlessFailure ].
	scheduler main hasEnded ifFalse: [ ^ self deadlockFailure ].
	result == false ifTrue: [ ^ InterleavingFailure kind: #assertion text: 'The block answered false' process: 'main' place: nil ].
	allowsLeftBehind ifTrue: [ ^ nil ].
	^ self leftBehindFailure
]

{ #category : 'accessing' }
ILRun >> hasFailed [
	^ failure isNotNil
]

{ #category : 'initialization' }
ILRun >> initialize [
	super initialize.
	alarm := 100000.
	allowsLeftBehind := false
]

{ #category : 'concluding' }
ILRun >> leftBehindFailure [
	| left |
	left := self leftProcesses.
	left ifEmpty: [ ^ nil ].
	^ self failure: #leftBehind text: 'The test is over, and a process it started still waits' processes: left
]

{ #category : 'concluding' }
ILRun >> leftProcesses [
	^ scheduler processes select: [ :each | each isLeft and: [ each ~~ scheduler timer ] ]
]

{ #category : 'initialization' }
ILRun >> library: aLibrary strategy: aStrategy [
	library := aLibrary.
	strategy := aStrategy
]

{ #category : 'accessing' }
ILRun >> log [
	^ log
]

{ #category : 'accessing' }
ILRun >> machine [
	^ machine
]

{ #category : 'running' }
ILRun >> newMain: aBlock [
	"The process must not know the test that SUnit runs now, or SUnit would watch the processes it starts"

	| process |
	DefaultExecutionEnvironment beActiveDuring: [ process := aBlock newProcess ].
	^ process
		  name: 'main';
		  yourself
]

{ #category : 'accessing' }
ILRun >> observer: anObject [
	"Told of each switch"

	observer := anObject
]

{ #category : 'accessing' }
ILRun >> outcome [
	"What the block answered, printed before the run was undone, or how it failed"

	^ outcome
]

{ #category : 'running' }
ILRun >> prepare: aBlock [
	| holder |
	changes := ILChanges new.
	log := ILAccessLog new library: library; yourself.
	scheduler := ILScheduler new.
	machine := ILMachine new.
	scheduler machine: machine library: library log: log changes: changes.
	scheduler strategy: strategy; observer: observer.
	machine library: library scheduler: scheduler log: log changes: changes.
	machine alarm: alarm.
	library beginRun: scheduler.
	strategy start: scheduler.
	holder := Array new: 1.
	main := self newMain: [ holder at: 1 put: aBlock value ].
	result := holder
]

{ #category : 'accessing' }
ILRun >> result [
	"What the block answered"

	^ result
]

{ #category : 'running' }
ILRun >> run: aBlock [
	"Whatever happens, the objects of the image are put back as they were"

	self prepare: aBlock.
	[
	scheduler start: main.
	machine run.
	self conclude ] ensure: [
		changes undo.
		library endRun ]
]

{ #category : 'accessing' }
ILRun >> scheduler [
	^ scheduler
]

{ #category : 'accessing' }
ILRun >> switches [
	"The schedule of this run"

	^ scheduler trace asArray
]
