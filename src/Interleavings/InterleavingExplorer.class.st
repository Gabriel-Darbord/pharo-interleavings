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

{ #category : 'testing' }
InterleavingExplorer class >> termination: aBlock then: finalBlock [
	"Answer a test that runs aBlock in a process, terminates this process, and then evaluates finalBlock. Without any switch the process comes to its end first"

	^ [
	  | process |
	  process := aBlock newProcess.
	  process name: 'the terminated process'.
	  process resume.
	  Processor yield.
	  process terminate.
	  finalBlock value ]
]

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

	^ self run: (InterleavingReport explorer: self block: aBlock) upTo: maxSwitches random: randomSchedules
]

{ #category : 'exploring' }
InterleavingExplorer >> check: aBlock startingWith: aSchedule [
	"The same, but try aSchedule first. When the code has changed since it was found, switch processes where this comes closest to it"

	| report |
	report := InterleavingReport explorer: self block: aBlock.
	aSchedule isEmpty ifFalse: [
		{
			ILLooseReplay.
			ILPlaceReplay } do: [ :each | report hasFailed ifFalse: [ self try: (each switches: aSchedule switches) for: report ] ] ].
	^ self run: report upTo: maxSwitches random: randomSchedules
]

{ #category : 'exploring' }
InterleavingExplorer >> checkTermination: aBlock then: finalBlock [
	"Run aBlock in a process, and terminate this process at each of its steps, one after the other. After that finalBlock looks at what is left, and fails as the block of `check:` does.
	With `maxSwitches:` greater than 1, the processes are also interrupted elsewhere"

	| report |
	report := InterleavingReport explorer: self block: (self class termination: aBlock then: finalBlock).
	report blockSource: ('(InterleavingExplorer termination: {1} then: {2})' format: {
				 (report sourceOf: aBlock).
				 (report sourceOf: finalBlock) }).
	^ self run: report upTo: (maxSwitches ifNil: [ 1 ]) random: 0
]

{ #category : 'replaying' }
InterleavingExplorer >> debug: aSchedule of: aBlock [
	"Run aBlock with this schedule, which makes it fail, and open the debugger just before it does"

	ILDebugging new
		explorer: self schedule: aSchedule block: aBlock;
		open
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
	^ (stopsAtFailure and: [ aReport hasFailed ]) or: [ aSearch isComplete ]
]

{ #category : 'private' }
InterleavingExplorer >> isTimeUp [
	^ deadline isNotNil and: [ Time microsecondClockValue > deadline ]
]

{ #category : 'accessing' }
InterleavingExplorer >> longestTime [
	"More than a check should ever take: the last run may begin just before the time limit, and a schedule that fails is then made shorter"

	^ timeLimit
		  ifNil: [ 1 day ]
		  ifNotNil: [ timeLimit * 3 + 1 minute ]
]

{ #category : 'settings' }
InterleavingExplorer >> maxSchedules: anInteger [
	"How many schedules the first part tries at most, the ones with the fewest switches first"

	maxSchedules := anInteger
]

{ #category : 'settings' }
InterleavingExplorer >> maxSteps: anInteger [
	"A run that goes through more places where processes can switch than this counts as one that never ends. Without it, this is a hundred times what the first run needs, and at least a million"

	maxSteps := anInteger
]

{ #category : 'settings' }
InterleavingExplorer >> maxSwitches: anInteger [
	"In the first part, try no schedule with more switches than this"

	maxSwitches := anInteger
]

{ #category : 'private' }
InterleavingExplorer >> mostRepeats [
	"A run is repeated when it found new places that processes share. In nearly all tests the second one finds no more"

	^ 20
]

{ #category : 'exploring' }
InterleavingExplorer >> newRunWith: aStrategy [
	^ (ILRun library: library strategy: aStrategy)
		  alarm: (maxSteps ifNil: [ self stepsOfFirstRun ]);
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
	"Run aBlock once, with this schedule. Answer the run, whose failure says how it ended. Signal an InterleavingMismatch when the schedule belongs to other code"

	^ self run: aBlock with: (ILReplay switches: aSchedule switches)
]

{ #category : 'exploring' }
InterleavingExplorer >> run: aReport upTo: switches random: count [
	| bounded |
	(stopsAtFailure and: [ aReport hasFailed ]) ifTrue: [ ^ aReport finish ].
	self useTime: 1 / 2.
	bounded := ILBoundedSearch new.
	bounded maxSwitches: switches.
	self search: bounded upTo: maxSchedules for: aReport.
	((self isDone: aReport after: bounded) or: [ count = 0 ]) ifFalse: [
		self useTime: 1.
		self search: (ILRandomSearch new seed: seed) upTo: count for: aReport ].
	^ aReport finish
]

{ #category : 'exploring' }
InterleavingExplorer >> run: aBlock with: aStrategy [
	| run |
	run := self newRunWith: aStrategy.
	run run: aBlock.
	maxSteps ifNil: [ maxSteps := run machine points * 100 min: self stepsOfFirstRun * 3 max: self stepsOfFirstRun ].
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

{ #category : 'exploring' }
InterleavingExplorer >> stepsOfFirstRun [
	"Nothing is known yet of how long the test should take"

	^ 1000000
]

{ #category : 'replaying' }
InterleavingExplorer >> tell: aFailure with: aSchedule of: aBlock [
	"Answer the story of a run that fails. What the processes share must be known before it is told, so there may be several runs. A run without end is told as far as one may want to read"

	| run |
	self mostRepeats timesRepeat: [
			run := self newRunWith: (ILReplay switches: aSchedule switches).
			aFailure kind = #endless ifTrue: [ run alarm: 3000 ].
			run
				tell;
				run: aBlock.
			run log hasGrown ifFalse: [ ^ run story ] ].
	^ run story
]

{ #category : 'settings' }
InterleavingExplorer >> timeLimit: aDuration [
	"Begin no other schedule after this time. The first part gets half of it. nil means no limit"

	timeLimit := aDuration
]

{ #category : 'accessing' }
InterleavingExplorer >> timeToShrink [
	^ timeLimit ifNil: [ 10 seconds ]
]

{ #category : 'exploring' }
InterleavingExplorer >> try: aStrategy for: aReport [
	"Processes switch at places they share, and a run may only just have found these"

	self mostRepeats timesRepeat: [
			| run |
			run := self run: aReport block with: aStrategy.
			aReport addRun: run.
			(run hasFailed or: [ run log hasGrown not ]) ifTrue: [ ^ self ] ]
]

{ #category : 'private' }
InterleavingExplorer >> useTime: aFraction [
	"The clock starts when a check begins"

	timeLimit ifNil: [ ^ deadline := nil ].
	deadline := aFraction = 1
		            ifTrue: [ deadline + (timeLimit asMicroseconds // 2) ]
		            ifFalse: [ Time microsecondClockValue + (timeLimit asMicroseconds // 2) ]
]
