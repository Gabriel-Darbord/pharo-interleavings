"
I say what an `InterleavingExplorer` found, and what it covered.

- `hasFailed`, `failure` and `schedule` are about the schedule that fails, already made as short as possible.
- `coverage` says what was tried: ""all schedules"", ""all schedules with at most 2 switches"", or so many random ones.
- `replay` runs the failing schedule again, `debug` does it in the debugger, and `confirm` in real processes of Pharo.
"
Class {
	#name : 'InterleavingReport',
	#superclass : 'Object',
	#instVars : [
		'explorer',
		'block',
		'failure',
		'schedule',
		'found',
		'searches',
		'schedules',
		'steps',
		'duration',
		'finalStates',
		'outcomes',
		'story',
		'isTimeUp',
		'differentSchedules',
		'blockSource'
	],
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'instance creation' }
InterleavingReport class >> explorer: anExplorer block: aBlock [
	^ self new
		  explorer: anExplorer block: aBlock;
		  yourself
]

{ #category : 'adding' }
InterleavingReport >> addRun: aRun [
	"What counts as a different schedule changes when one more place is found to be shared. The search then begins again, and so does the count"

	schedules := schedules + 1.
	steps := steps + aRun machine points.
	(aRun hasFailed and: [ failure isNil ]) ifTrue: [
		failure := aRun failure.
		found := InterleavingSchedule switches: aRun switches ].
	aRun log hasGrown ifTrue: [ ^ finalStates removeAll ].
	aRun scheduler cutShort ifTrue: [ ^ self ].
	finalStates add: aRun scheduler pastKey.
	differentSchedules := differentSchedules max: finalStates size.
	outcomes add: aRun outcome
]

{ #category : 'adding' }
InterleavingReport >> addSearch: aSearch [
	searches add: aSearch.
	finalStates := Set new.
	isTimeUp := false
]

{ #category : 'printing' }
InterleavingReport >> asTestMethod [
	"A test to keep. It begins with the schedule that failed, or with one that is close to it once the code has changed"

	^ String streamContents: [ :stream |
		  stream << 'testSchedule'; lf; tab; << 'self'; lf; tab; tab; << 'assertInterleavings: '; << self blockSource; lf; tab; tab; << 'startingWith: '; print: schedule asArray ]
]

{ #category : 'adding' }
InterleavingReport >> beTimeUp [
	isTimeUp := true
]

{ #category : 'accessing' }
InterleavingReport >> block [
	^ block
]

{ #category : 'printing' }
InterleavingReport >> blockSource [
	^ blockSource
]

{ #category : 'initialization' }
InterleavingReport >> blockSource: aString [
	"The expression that makes my block, for the code I print"

	blockSource := aString
]

{ #category : 'playing again' }
InterleavingReport >> confirm [
	"Run the failing schedule with the real processes of Pharo. Answer an InterleavingConfirmation, or nil when nothing failed"

	self hasFailed ifFalse: [ ^ nil ].
	^ InterleavingConfirmation new
		  explorer: explorer block: block schedule: schedule failure: failure;
		  confirm;
		  yourself
]

{ #category : 'accessing' }
InterleavingReport >> coverage [
	^ searches
		  ifEmpty: [ 'one schedule' ]
		  ifNotEmpty: [ ' and ' join: (searches collect: [ :each | each coverage ]) ]
]

{ #category : 'playing again' }
InterleavingReport >> debug [
	"Open the debugger just before the step that makes the test fail"

	self hasFailed ifTrue: [ explorer debug: schedule of: block ]
]

{ #category : 'accessing' }
InterleavingReport >> differentSchedules [
	"How many of the schedules that ran to the end differ in what the processes saw. Two schedules are the same when each read finds the value of the same write, and the writes of each variable come in the same order. With both parts of the search, this is the greater of their two counts"

	^ differentSchedules
]

{ #category : 'accessing' }
InterleavingReport >> duration [
	^ duration
]

{ #category : 'printing' }
InterleavingReport >> effort [
	^ '{1} schedule{2} in {3} ms' format: {
		  schedules.
		  (schedules = 1
			   ifTrue: [ '' ]
			   ifFalse: [ 's' ]).
		  duration asMilliSeconds }
]

{ #category : 'initialization' }
InterleavingReport >> explorer: anExplorer block: aBlock [
	explorer := anExplorer.
	block := aBlock.
	self blockSource: (self sourceOf: aBlock)
]

{ #category : 'accessing' }
InterleavingReport >> failure [
	"An InterleavingFailure, or nil"

	^ failure
]

{ #category : 'adding' }
InterleavingReport >> finish [
	"Make the failing schedule as short as possible, and tell it"

	duration := Duration microSeconds: Time microsecondClockValue - duration.
	found ifNil: [ ^ self ].
	self shrink.
	story := explorer tell: failure with: schedule of: block
]

{ #category : 'accessing' }
InterleavingReport >> found [
	"The schedule that failed first, before it was made shorter"

	^ found
]

{ #category : 'accessing' }
InterleavingReport >> hasFailed [
	^ failure isNotNil
]

{ #category : 'initialization' }
InterleavingReport >> initialize [
	super initialize.
	searches := OrderedCollection new.
	schedules := steps := differentSchedules := 0.
	finalStates := Set new.
	outcomes := Bag new.
	isTimeUp := false.
	duration := Time microsecondClockValue
]

{ #category : 'accessing' }
InterleavingReport >> isComplete [
	"Whether all schedules were tried"

	^ searches isNotEmpty and: [ searches first isComplete ]
]

{ #category : 'accessing' }
InterleavingReport >> outcomes [
	"A bag of what the test answered, or of how it failed, once for each schedule that ran to the end"

	^ outcomes
]

{ #category : 'printing' }
InterleavingReport >> printOn: aStream [
	self hasFailed ifFalse: [
		^ aStream << ('No failure in {1}. {2}' format: {
				   self coverage.
				   self effort }) ].
	aStream << failure text.
	story ifNotNil: [
		aStream
			lf;
			lf;
			print: story ].
	aStream
		lf;
		lf;
		<< self effort;
		<< '. As a test to keep:';
		lf;
		lf;
		<< self asTestMethod
]

{ #category : 'playing again' }
InterleavingReport >> replay [
	"Run the failing schedule again. Answer how it failed, which is an InterleavingFailure"

	self hasFailed ifFalse: [ ^ nil ].
	^ (explorer replay: schedule of: block) failure
]

{ #category : 'accessing' }
InterleavingReport >> schedule [
	"The shortest schedule that fails, or nil"

	^ schedule
]

{ #category : 'accessing' }
InterleavingReport >> schedules [
	"How many schedules were run, also those that stopped early because the rest was known"

	^ schedules
]

{ #category : 'adding' }
InterleavingReport >> shrink [
	| shrinker |
	shrinker := ILShrinker new
		            explorer: explorer block: block failure: failure switches: found switches;
		            shrink;
		            yourself.
	schedule := InterleavingSchedule switches: shrinker switches.
	failure := shrinker failure
]

{ #category : 'initialization' }
InterleavingReport >> sourceOf: aBlock [
	^ [ aBlock sourceNode sourceCode ] on: Error do: [ '[ ... ]' ]
]

{ #category : 'accessing' }
InterleavingReport >> steps [
	"The places where processes can switch that all runs went through"

	^ steps
]

{ #category : 'accessing' }
InterleavingReport >> story [
	"What each process does under the schedule that fails, or nil. It prints as text"

	^ story
]
