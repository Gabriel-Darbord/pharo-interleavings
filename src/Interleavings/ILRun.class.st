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
		'outcome',
		'story',
		'failingContext'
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
	story ifNotNil: [ story finish: self ].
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
		  text: (machine isFrozen
				   ifTrue: [ 'The run does not end. The virtual machine follows a circle of contexts or of processes, so Pharo would freeze' ]
				   ifFalse: [ 'The run did not end after {1} steps' format: { alarm } ])
		  processes: (self leftProcesses reject: [ :each | each == scheduler active ])
]

{ #category : 'accessing' }
ILRun >> failingContext [
	"The method under test in which an exception was signalled that nothing handled, or nil"

	^ failingContext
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

	failingContext := ILFrame outsideOfSystem: (InterleavingFailure causeOf: anException) signalerContext.
	^ InterleavingFailure ofException: anException process: scheduler active name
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

{ #category : 'testing' }
ILRun >> isFrozen [
	"Whether real processes would stop all of Pharo at the end of this run"

	^ machine isFrozen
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
ILRun >> newLog [
	^ story
		  ifNil: [ ILAccessLog new ]
		  ifNotNil: [ ILStoryLog new story: story machine: machine; yourself ]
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
ILRun >> outcome [
	"What the block answered, printed before the run was undone, or how it failed"

	^ outcome
]

{ #category : 'running' }
ILRun >> prepare: aBlock [
	| holder |
	changes := ILChanges new.
	machine ifNil: [ machine := ILMachine new ].
	scheduler ifNil: [ scheduler := ILScheduler new ].
	log := self newLog library: library; yourself.
	scheduler machine: machine library: library log: log changes: changes.
	scheduler strategy: strategy; observer: story.
	machine library: library scheduler: scheduler log: log changes: changes.
	machine alarm: alarm.
	library beginRun: scheduler.
	strategy start: scheduler.
	holder := Array new: 1.
	main := self newMain: [ holder at: 1 put: aBlock value ].
	result := holder
]

{ #category : 'printing' }
ILRun >> printOn: aStream [
	failure ifNotNil: [ ^ aStream print: failure ].
	aStream << 'No failure. The block answered '; print: outcome
]

{ #category : 'settings' }
ILRun >> recordOn: anILRecorder [
	"Note what real processes have to do to run in the same order"

	machine := ILRecordingMachine new.
	scheduler := anILRecorder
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
	self withoutInterruption: [
			[
				scheduler start: main.
				machine run.
				self conclude ] ensure: [ self undo ] ]
]

{ #category : 'accessing' }
ILRun >> scheduler [
	^ scheduler
]

{ #category : 'running' }
ILRun >> stop: aBlock when: aCondition [
	"Run aBlock until the machine is where aCondition tells it to stop, and leave everything as it is there. Whoever calls me has to send `undo` in the end. Answer the process that goes on there, or nil when the run did not come to this place"

	self watch.
	self prepare: aBlock.
	aCondition value: machine.
	scheduler start: main.
	machine run.
	scheduler release.
	library endRun.
	machine isStopped ifFalse: [
		self undo.
		^ nil ].
	^ scheduler active process
]

{ #category : 'accessing' }
ILRun >> story [
	^ story
]

{ #category : 'accessing' }
ILRun >> switches [
	"The schedule of this run"

	^ scheduler trace asArray
]

{ #category : 'settings' }
ILRun >> tell [
	"Keep what happens, to tell it afterwards. This takes much longer"

	story := ILStory new
]

{ #category : 'running' }
ILRun >> undo [
	changes undo.
	library endRun
]

{ #category : 'settings' }
ILRun >> watch [
	"Let the machine remember the last steps, and stop where it is told to"

	machine := ILWatchingMachine new
]

{ #category : 'running' }
ILRun >> withoutInterruption: aBlock [
	"The test may change objects that all of the image uses, such as the finalization registry or the table of symbols. No other process may see them, or change them too, before they are put back. The other processes go on between two runs"

	| process priority |
	process := Processor activeProcess.
	priority := process priority.
	process priority: Processor highestPriority.
	aBlock ensure: [ process priority: priority ]
]
