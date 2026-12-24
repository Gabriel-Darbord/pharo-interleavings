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
		'failures',
		'story',
		'isTimeUp',
		'differentSchedules'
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

{ #category : 'adding' }
InterleavingReport >> beTimeUp [
	isTimeUp := true
]

{ #category : 'accessing' }
InterleavingReport >> block [
	^ block
]

{ #category : 'accessing' }
InterleavingReport >> coverage [
	^ ' and ' join: (searches collect: [ :each | each coverage ])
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

{ #category : 'initialization' }
InterleavingReport >> explorer: anExplorer block: aBlock [
	explorer := anExplorer.
	block := aBlock
]

{ #category : 'accessing' }
InterleavingReport >> failure [
	"An InterleavingFailure, or nil"

	^ failure
]

{ #category : 'adding' }
InterleavingReport >> finish [
	duration := Duration microSeconds: Time microsecondClockValue - duration.
	found ifNotNil: [ schedule := found ]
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
	outcomes := Bag new.
	isTimeUp := false.
	duration := Time microsecondClockValue
]

{ #category : 'accessing' }
InterleavingReport >> isComplete [
	"Whether all schedules were tried"

	^ searches first isComplete
]

{ #category : 'accessing' }
InterleavingReport >> outcomes [
	"A bag of what the test answered, or of how it failed, once for each schedule that ran to the end"

	^ outcomes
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

{ #category : 'accessing' }
InterleavingReport >> steps [
	"The places where processes can switch that all runs went through"

	^ steps
]
