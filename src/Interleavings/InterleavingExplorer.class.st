"
I run a test again and again, and decide each time which of its processes goes on at each step. I find the schedules that make it fail.

```smalltalk
InterleavingExplorer new check: [
	| count done |
	count := 0.
	done := Semaphore new.
	2 timesRepeat: [ [ | seen | seen := count. Processor yield. count := seen + 1. done signal ] fork ].
	done wait; wait.
	count = 2 ]
```

The test is a block. It fails when it answers false, when an assertion fails, when nothing handles an exception in any of its processes, when it waits for ever, or when it leaves a process behind that does. It has to make its processes, semaphores and delays itself, each time it runs.

I first try all schedules in the order of their number of switches, then random ones. I answer an `InterleavingReport`, which says what was covered.

How much I try:
- `maxSwitches:`, the most switches of a schedule in the first part; without a limit I go on until all schedules are tried or another limit is reached;
- `maxSchedules:`, how many schedules the first part may try;
- `randomSchedules:` and `seed:`, for the second part;
- `timeLimit:`, for both.

What counts as a failure:
- `allowProcessesLeftBehind`, when the test may leave processes that wait;
- `maxSteps:`, after how many steps a run counts as one that never ends.
"
Class {
	#name : 'InterleavingExplorer',
	#superclass : 'Object',
	#instVars : [
		'library',
		'maxSwitches',
		'maxSchedules',
		'randomSchedules',
		'seed',
		'timeLimit',
		'maxSteps',
		'allowsLeftBehind',
		'stopsAtFailure',
		'deadline'
	],
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'settings' }
InterleavingExplorer >> allowModule: aString [
	"Let the test call the primitives of this plugin. Each call is one step, and what it does outside the image is not put back"

	library allowModule: aString
]

{ #category : 'settings' }
InterleavingExplorer >> allowProcessesLeftBehind [
	"A process that still waits when the test is over is no failure"

	allowsLeftBehind := true
]

{ #category : 'exploring' }
InterleavingExplorer >> check: aBlock [
	"Answer an InterleavingReport. Signal an InterleavingLimit when aBlock does something the library cannot control"

	| report bounded |
	report := InterleavingReport explorer: self block: aBlock.
	self useTime: 1 / 2.
	bounded := ILBoundedSearch new.
	bounded maxSwitches: maxSwitches.
	self search: bounded upTo: maxSchedules for: report.
	(self isDone: report after: bounded) ifFalse: [
		self useTime: 1.
		self search: (ILRandomSearch new seed: seed) upTo: randomSchedules for: report ].
	report finish.
	^ report
]

{ #category : 'settings' }
InterleavingExplorer >> goOnAfterFailures [
	"Try all schedules, and count how often each way to fail comes. The report tells the first one"

	stopsAtFailure := false
]

{ #category : 'initialization' }
InterleavingExplorer >> initialize [
	super initialize.
	library := ILLibrary new.
	maxSchedules := 5000.
	randomSchedules := 5000.
	seed := 1.
	timeLimit := 10 seconds.
	allowsLeftBehind := false.
	stopsAtFailure := true
]

{ #category : 'exploring' }
InterleavingExplorer >> isDone: aReport after: aSearch [
	^ (stopsAtFailure and: [ aReport hasFailed ]) or: [ aSearch isComplete or: [ randomSchedules = 0 ] ]
]

{ #category : 'private' }
InterleavingExplorer >> isTimeUp [
	^ deadline isNotNil and: [ Time microsecondClockValue > deadline ]
]

{ #category : 'settings' }
InterleavingExplorer >> maxSchedules: anInteger [
	"How many schedules the first part tries at most, the ones with the fewest switches first"

	maxSchedules := anInteger
]

{ #category : 'settings' }
InterleavingExplorer >> maxSteps: anInteger [
	"A run that goes through more places where processes can switch than this counts as one that never ends. Without it, this is a hundred times what the first run needs, and at least 100,000"

	maxSteps := anInteger
]

{ #category : 'settings' }
InterleavingExplorer >> maxSwitches: anInteger [
	"In the first part, try no schedule with more switches than this"

	maxSwitches := anInteger
]

{ #category : 'exploring' }
InterleavingExplorer >> newRunWith: aStrategy [
	^ (ILRun library: library strategy: aStrategy)
		  alarm: (maxSteps ifNil: [ 3000000 ]);
		  allowsLeftBehind: allowsLeftBehind;
		  yourself
]

{ #category : 'settings' }
InterleavingExplorer >> randomSchedules: anInteger [
	"How many random schedules the second part tries. It is skipped when the first part tried all there are"

	randomSchedules := anInteger
]

{ #category : 'replaying' }
InterleavingExplorer >> replay: aSchedule of: aBlock [
	"Run aBlock once, with this schedule. Answer the run, whose failure says how it ended"

	^ self run: aBlock with: (ILReplay switches: aSchedule switches)
]

{ #category : 'exploring' }
InterleavingExplorer >> run: aBlock with: aStrategy [
	| run |
	run := self newRunWith: aStrategy.
	run run: aBlock.
	maxSteps ifNil: [ maxSteps := run machine points * 100 max: 100000 ].
	^ run
]

{ #category : 'exploring' }
InterleavingExplorer >> search: aSearch upTo: count for: aReport [
	aReport addSearch: aSearch.
	[ aSearch schedules < count and: [ aSearch prepareRun: library ] ] whileTrue: [
		| run |
		run := self run: aReport block with: aSearch.
		aSearch endRun: run.
		aReport addRun: run.
		(run hasFailed and: [ stopsAtFailure ]) ifTrue: [ ^ self ].
		self isTimeUp ifTrue: [ ^ aReport beTimeUp ].
		Processor yield ]
]

{ #category : 'settings' }
InterleavingExplorer >> seed: anInteger [
	"The same seed gives the same random schedules"

	seed := anInteger
]

{ #category : 'settings' }
InterleavingExplorer >> timeLimit: aDuration [
	"Begin no other schedule after this time. The first part gets half of it. nil means no limit"

	timeLimit := aDuration
]

{ #category : 'private' }
InterleavingExplorer >> useTime: aFraction [
	"The clock starts when a check begins"

	timeLimit ifNil: [ ^ deadline := nil ].
	deadline := aFraction = 1
		            ifTrue: [ deadline + (timeLimit asMicroseconds // 2) ]
		            ifFalse: [ Time microsecondClockValue + (timeLimit asMicroseconds // 2) ]
]
