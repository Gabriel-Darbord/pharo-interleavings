"
I decide which process of a run goes on, by the rules of the virtual machine of Pharo.

The processes are real instances of `Process`, but they are only in the lists of a `ProcessorScheduler` of my own, so the virtual machine never runs them. My primitives (`signal`, `wait`, `resume`, `suspend`, `yield`) do to these lists what those of the virtual machine do.

- A process gives way when it waits, ends, yields, or when one of higher priority is ready.
- When something of higher priority interrupts it, a process goes to the back of the list of its priority, and the first of this list goes on. This is how two processes of the same priority come to interleave in Pharo. I offer this choice to my `strategy`, at the places where the virtual machine could do it.
- Time is mine too. The clock moves when every process waits, or when the strategy decides that the next delay expires now.
"
Class {
	#name : 'ILScheduler',
	#superclass : 'Object',
	#instVars : [
		'machine',
		'library',
		'log',
		'strategy',
		'processor',
		'active',
		'processes',
		'semaphores',
		'semaphoreHash',
		'clock',
		'clockLocation',
		'clockReads',
		'delayScheduler',
		'timer',
		'timerSemaphore',
		'yields',
		'skips',
		'arrived',
		'main',
		'trace',
		'lists',
		'changes',
		'activeDelayIndex',
		'lateTimers',
		'cutsSpins',
		'observer',
		'sliceLimit',
		'switchedAt',
		'cutShort',
		'enteredAt',
		'isInterrupting',
		'isExpiring',
		'labels',
		'isTangled'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'accessing' }
ILScheduler class >> startOfTime [
	"The clock of each run begins on 1 January 2000, in microseconds since 1901 as the virtual machine counts them, so that a run does not depend on the day"

	^ 3124224000 * 1000000
]

{ #category : 'accessing' }
ILScheduler >> active [

	^ active
]

{ #category : 'accessing' }
ILScheduler >> activeStep [
	"How many places where processes can switch the active process went through"

	^ active steps + machine points - enteredAt
]

{ #category : 'processes' }
ILScheduler >> add: anILProcess [
	processes at: anILProcess process put: anILProcess.
	log register: anILProcess.
	^ anILProcess
]

{ #category : 'lists' }
ILScheduler >> add: aProcess toEndOf: aList [
	"What the virtual machine does. The first two variables of a list are its first and its last process, and those of a process are the next one in the list, its context, its priority and its list. A list that has a first process and no last one comes from `remove:from:`"

	(aList instVarAt: 1)
		ifNil: [ aList instVarAt: 1 put: aProcess ]
		ifNotNil: [ (aList instVarAt: 2) ifNotNil: [ :last | last instVarAt: 1 put: aProcess ] ].
	aList instVarAt: 2 put: aProcess.
	aProcess instVarAt: 4 put: aList
]

{ #category : 'lists' }
ILScheduler >> add: aProcess toStartOf: aList [

	(aList instVarAt: 1) ifNil: [ aList instVarAt: 2 put: aProcess ] ifNotNil: [ :first | aProcess instVarAt: 1 put: first ].
	aList instVarAt: 1 put: aProcess.
	aProcess instVarAt: 4 put: aList
]

{ #category : 'semaphores' }
ILScheduler >> adopt: anObject [
	"The run has made a semaphore or a process"

	(anObject isKindOf: Semaphore) ifFalse: [ ^ labels at: anObject put: active newChildLabel ].
	self adopt: anObject by: active
]

{ #category : 'semaphores' }
ILScheduler >> adopt: aSemaphore by: anILProcess [

	semaphores at: aSemaphore put: (ILSemaphore new
			 semaphore: aSemaphore list: aSemaphore id: anILProcess nextKey;
			 yourself)
]

{ #category : 'time' }
ILScheduler >> adoptDelayScheduler [
	"What it consists of gets the same names in each run, whoever uses the first delay"

	| parts |
	parts := (1 to: delayScheduler class instSize) collect: [ :index | delayScheduler instVarAt: index ].
	log
		current: timer;
		create: delayScheduler.
	parts do: [ :each |
			(each isKindOf: Semaphore) ifTrue: [ self adopt: each by: timer ].
			(each isKindOf: Heap) ifTrue: [
					log
						create: each;
						create: (each instVarNamed: #array) ] ].
	log current: active
]

{ #category : 'deciding' }
ILScheduler >> atSwitchPoint [
	"The virtual machine could switch processes here. Something another process could notice was done since the last such place, or nothing"

	| offers |
	log advance: active.
	offers := log visible or: [ arrived ].
	self countStep.
	log beginStep.
	skips > 0 ifTrue: [
			skips := skips - 1.
			^ self preempt ].
	machine points - switchedAt > sliceLimit ifTrue: [ ^ self endSlice ].
	(strategy insistsAt: machine points) ifTrue: [ ^ self offerChoice ].
	offers ifFalse: [ ^ self ].
	arrived := false.
	(active isTurningAt: machine suspendContext) ifTrue: [
			cutsSpins := true.
			^ self ].
	self offerChoice
]

{ #category : 'deciding' }
ILScheduler >> candidates [
	"Those who could get the turn now, in the order of the choices: the processes that wait for their turn at the priority of the active one, then nil for the time"

	| found |
	found := OrderedCollection new.
	yields ifTrue: [ self processesOf: self readyList do: [ :each | found add: each ] ].
	self isTimerPending ifTrue: [ found add: nil ].
	^ found
]

{ #category : 'semaphores' }
ILScheduler >> changed: anILSemaphore [
	"Keep semaphoreHash the sum of the states of all semaphores"

	| hash |
	hash := ILProcess mix: anILSemaphore id with: anILSemaphore excessSignals.
	self processesOf: anILSemaphore list do: [ :each | hash := ILProcess mix: hash with: each id ].
	semaphoreHash := ILProcess add: semaphoreHash - anILSemaphore hash to: hash.
	anILSemaphore hash: hash
]

{ #category : 'accessing' }
ILScheduler >> code [
	^ machine compiledCode
]

{ #category : 'accessing' }
ILScheduler >> context [
	"That of the active process"

	^ machine context
]

{ #category : 'deciding' }
ILScheduler >> countStep [

	log visible
		ifTrue: [
				active idle: 0.
				active rereads: (log fresh
						 ifTrue: [ 0 ]
						 ifFalse: [ active rereads + 1 ]) ]
		ifFalse: [ active idle: active idle + 1 ]
]

{ #category : 'deciding' }
ILScheduler >> cutRun [
	"For the strategy: nothing new can come of this run"

	cutShort := true.
	machine stop
]

{ #category : 'accessing' }
ILScheduler >> cutShort [
	"Whether the strategy ended the run, because it goes on as another one did"

	^ cutShort
]

{ #category : 'accessing' }
ILScheduler >> cutsSpins [
	"Whether some process that only read the same thing again and again was not interrupted at each turn"

	^ cutsSpins
]

{ #category : 'deciding' }
ILScheduler >> endSlice [
	"No process keeps the processor for ever: sooner or later something interrupts it"

	switchedAt := machine points.
	(self readyList instVarAt: 1) ifNil: [ ^ self ].
	strategy gaveWay: active.
	self preempt
]

{ #category : 'time' }
ILScheduler >> expireNextDelay [
	"Time moves on until the first delay is over, and the virtual machine then signals the semaphore of the scheduler of delays"

	clock := clock max: (delayScheduler instVarAt: activeDelayIndex) resumptionTick.
	clockReads := 0.
	isExpiring := true.
	log current: timer.
	log writeLocation: clockLocation.
	active ifNotNil: [ log current: active ].
	timer mix: 8.
	self signalTimer
]

{ #category : 'accessing' }
ILScheduler >> hasLateTimers [
	"Whether something still used delays long after the test ended, and was stopped"

	^ lateTimers > 100
]

{ #category : 'switching' }
ILScheduler >> idle [
	"No process can go on. Time passes until the next delay expires, if there is one"

	self leaveActive.
	self isTimerPending ifFalse: [ ^ machine stop ].
	main hasEnded ifTrue: [
		lateTimers := lateTimers + 1.
		self hasLateTimers ifTrue: [ ^ machine stop ] ].
	active steps: self activeStep.
	active := nil.
	self expireNextDelay
]

{ #category : 'deciding' }
ILScheduler >> idleSteps [
	"How many steps that nobody can notice each process that waits for its turn has made. When there are at least two of them, such a step lets a process give its turn away once more"

	| list steps |
	list := self readyList.
	(self sizeOf: list) < 2 ifTrue: [ ^ #(  ) ].
	steps := OrderedCollection new.
	self processesOf: list do: [ :each | steps add: each idle ].
	^ steps asArray
]

{ #category : 'initialization' }
ILScheduler >> initialize [

	super initialize.
	processes := IdentityDictionary new.
	semaphores := IdentityDictionary new.
	labels := IdentityDictionary new.
	semaphoreHash := clockReads := skips := switchedAt := enteredAt := lateTimers := 0.
	clock := self class startOfTime.
	arrived := cutsSpins := cutShort := isInterrupting := isExpiring := isTangled := false.
	sliceLimit := 100000.
	trace := OrderedCollection new.
	yields := Smalltalk vm processPreemptionYields.
	self initializeProcessor
]

{ #category : 'initialization' }
ILScheduler >> initializeProcessor [

	lists := (1 to: 80) collect: [ :each | ProcessList new ] as: Array.
	processor := ProcessorScheduler basicNew.
	processor instVarNamed: #quiescentProcessLists put: lists
]

{ #category : 'switching' }
ILScheduler >> interruptActive [

	yields
		ifTrue: [ self add: active process toEndOf: self readyList ]
		ifFalse: [ self add: active process toStartOf: self readyList ]
]

{ #category : 'accessing' }
ILScheduler >> isExpiring [
	"Whether the process of the delays gets its turn because a delay is over"

	^ isExpiring
]

{ #category : 'accessing' }
ILScheduler >> isInterrupting [
	"Whether the active process loses its turn without having asked for it"

	^ isInterrupting
]

{ #category : 'accessing' }
ILScheduler >> isTangled [
	"Whether the test resumed a process that was in a list already. Then lists can share processes, and lose some"

	^ isTangled
]

{ #category : 'time' }
ILScheduler >> isTimerPending [
	"Whether some process waits for a delay, and the scheduler of delays waits for the time to come"

	^ delayScheduler isNotNil and: [
		  (delayScheduler instVarAt: activeDelayIndex) isNotNil and: [ timerSemaphore isNotNil and: [ (self semaphoreFor: timerSemaphore) hasWaiters ] ] ]
]

{ #category : 'processes' }
ILScheduler >> known: aProcess [
	"Answer what is known of aProcess, which the run may only just have made"

	^ processes at: aProcess ifAbsent: [
		  | label |
		  label := labels at: aProcess ifAbsent: [
			           InterleavingLimit signal: ('the process {1} was not made by the test, and the library does not control it' format: { aProcess name }) ].
		  self add: (active newChildFor: aProcess label: label index: processes size + 1) ]
]

{ #category : 'switching' }
ILScheduler >> leaveActive [
	"The context of a process that has ended has no sender left"

	| stopped |
	active ifNil: [ ^ self ].
	stopped := machine suspendContext.
	active process instVarAt: 2 put: stopped.
	(stopped sender isNil and: [ (active process instVarAt: 4) isNil ]) ifTrue: [
			active hasEnded ifFalse: [
					active
						beEnded;
						mix: 9 ] ]
]

{ #category : 'initialization' }
ILScheduler >> machine: aMachine library: aLibrary log: aLog changes: aChanges [

	machine := aMachine.
	library := aLibrary.
	log := aLog.
	changes := aChanges.
	clockLocation := log newLocation: 1
]

{ #category : 'accessing' }
ILScheduler >> main [

	^ main
]

{ #category : 'switching' }
ILScheduler >> nextReady [
	"Take the first process of the highest priority out of its list, or answer nil. The virtual machine drops a process whose context has returned, and one that still runs, because it has no context"

	lists size to: 1 by: -1 do: [ :priority |
			| list |
			list := lists at: priority.
			[ (list instVarAt: 1) isNil ] whileFalse: [
					| next stopped |
					next := self removeFirstOf: list.
					stopped := next instVarAt: 2.
					(stopped isNil or: [ stopped isDead ]) ifFalse: [ ^ processes at: next ] ] ].
	^ nil
]

{ #category : 'accessing' }
ILScheduler >> observer: anObject [
	"Told of each switch, when somebody wants to tell the story of the run"

	observer := anObject
]

{ #category : 'deciding' }
ILScheduler >> offerChoice [
	"Go on, or let one of the others go on: 1 for the first of the list, 2 for the second. The last choice is that the next delay expires"

	| others choices choice |
	others := yields
		          ifTrue: [ self sizeOf: self readyList ]
		          ifFalse: [ 0 ].
	choices := others.
	self isTimerPending ifTrue: [ choices := choices + 1 ].
	choices = 0 ifTrue: [ ^ self ].
	choice := strategy chooseAmong: choices in: self.
	choice = 0 ifFalse: [ self take: choice of: others ]
]

{ #category : 'semaphores' }
ILScheduler >> outsider: aSemaphore [
	(aSemaphore instVarAt: 1) ifNotNil: [ :waiting |
		InterleavingLimit signal: ('a process that the library does not control, {1}, waits for a semaphore the test uses' format: { waiting name }) ].
	^ ILSemaphore new
		  semaphore: aSemaphore list: Semaphore new id: (library nameOfOutsider: aSemaphore);
		  yourself
]

{ #category : 'deciding' }
ILScheduler >> pastKey [
	"The sum of the pasts of all processes and of the states of all semaphores. At the end of a run it says which schedule this was, whatever the order of the steps that do not matter to each other"

	^ processes inject: semaphoreHash into: [ :sum :each | ILProcess add: sum to: (ILProcess mix: each id with: each hash) ]
]

{ #category : 'accessing' }
ILScheduler >> place [
	"The method the active process is in"

	^ machine place
]

{ #category : 'accessing' }
ILScheduler >> point [
	"How many places where processes could switch the run went through"

	^ machine points
]

{ #category : 'switching' }
ILScheduler >> preempt [
	"Something of higher priority interrupted the active process. Whatever it was, the first of the list goes on after it. This may be the same process, so it needs its context first"

	self add: active process toEndOf: self readyList.
	self leaveActive.
	isInterrupting := true.
	self transferTo: (self nextReady ifNil: [ ^ self idle ])
]

{ #category : 'accessing' }
ILScheduler >> processFor: aProcess [

	^ processes at: aProcess ifAbsent: [ nil ]
]

{ #category : 'accessing' }
ILScheduler >> processes [
	"In the order in which they came to life"

	^ processes values sorted: [ :a :b | a index <= b index ]
]

{ #category : 'lists' }
ILScheduler >> processesOf: aList do: aBlock [
	"The processes of aList in their order. The list ends with its last process, whatever comes next. When a test resumes a process that is in a list already, the virtual machine puts it into a list again, and the processes can then form a circle"

	| each last left |
	each := aList instVarAt: 1.
	last := aList instVarAt: 2.
	left := processes size.
	[ each isNil or: [ left = 0 ] ] whileFalse: [
			aBlock value: (processes at: each).
			left := left - 1.
			each := each == last
				        ifTrue: [ nil ]
				        ifFalse: [ each instVarAt: 1 ] ]
]

{ #category : 'accessing' }
ILScheduler >> processor [

	^ processor
]

{ #category : 'time' }
ILScheduler >> readClock [
	"In microseconds. A process that does nothing but look at the clock would never see it move, so it moves a little after a while"

	clockReads := clockReads + 1.
	log readLocation: clockLocation.
	clockReads > 1000 ifTrue: [
			cutsSpins := true.
			clock := clock + 1000.
			log writeLocation: clockLocation ].
	^ clock
]

{ #category : 'lists' }
ILScheduler >> readyList [
	"The processes that wait for their turn at the priority of the active one"

	^ lists at: active process priority
]

{ #category : 'lists' }
ILScheduler >> readyProcesses [
	"In the order in which they would get their turn"

	| ready |
	ready := OrderedCollection new.
	lists reverseDo: [ :list | self processesOf: list do: [ :each | ready add: each ] ].
	^ ready
]

{ #category : 'processes' }
ILScheduler >> register: aProcess id: anInteger [
	^ self add: (ILProcess on: aProcess id: anInteger index: processes size + 1)
]

{ #category : 'switching' }
ILScheduler >> release [
	"Hand the processes over to Pharo, each of them suspended or waiting for its semaphore"

	self leaveActive.
	lists do: [ :each | [ (each instVarAt: 1) isNil ] whileFalse: [ (self removeFirstOf: each) instVarAt: 4 put: nil ] ]
]

{ #category : 'lists' }
ILScheduler >> remove: aProcess from: aList [
	"Answer whether aProcess was there. This does what the virtual machine does, also with a process that is there twice"

	| previous each left |
	each := aList instVarAt: 1.
	each == aProcess ifTrue: [
			aList instVarAt: 1 put: (aProcess instVarAt: 1).
			(aList instVarAt: 2) == aProcess ifTrue: [ aList instVarAt: 2 put: nil ].
			aProcess instVarAt: 1 put: nil.
			^ true ].
	left := processes size.
	[ each isNil ] whileFalse: [
			previous := each.
			each := each instVarAt: 1.
			each == aProcess ifTrue: [
					previous instVarAt: 1 put: (aProcess instVarAt: 1).
					(aList instVarAt: 2) == aProcess ifTrue: [ aList instVarAt: 2 put: previous ].
					aProcess instVarAt: 1 put: nil.
					^ true ].
			left := left - 1.
			left = 0 ifTrue: [
					machine freeze.
					^ true ] ].
	^ false
]

{ #category : 'lists' }
ILScheduler >> removeFirstOf: aList [

	| first |
	first := aList instVarAt: 1.
	first == (aList instVarAt: 2)
		ifTrue: [
				aList
					instVarAt: 1 put: nil;
					instVarAt: 2 put: nil ]
		ifFalse: [ aList instVarAt: 1 put: (first instVarAt: 1) ].
	first instVarAt: 1 put: nil.
	^ first
]

{ #category : 'primitives' }
ILScheduler >> resume: aProcess [
	"Answer whether it could be done. A process that runs, or that has ended, has no context to resume. The virtual machine does not look whether aProcess is in a list already"

	| known |
	known := self known: aProcess.
	((aProcess instVarAt: 2) isKindOf: Context) ifFalse: [ ^ false ].
	(aProcess instVarAt: 4) ifNotNil: [ isTangled := true ].
	log note: #resumes of: known name.
	log disturb: known.
	log beVisible.
	active mix: 3.
	self wake: known.
	self updateMachine.
	^ true
]

{ #category : 'semaphores' }
ILScheduler >> semaphoreFor: aSemaphore [
	^ semaphores at: aSemaphore ifAbsentPut: [ self outsider: aSemaphore ]
]

{ #category : 'semaphores' }
ILScheduler >> setSignals: anInteger of: anILSemaphore [

	| semaphore |
	semaphore := anILSemaphore semaphore.
	anILSemaphore isOutside ifTrue: [
			changes
				object: semaphore
				slot: 3
				from: (semaphore instVarAt: 3)
				to: anInteger ].
	semaphore instVarAt: 3 put: anInteger
]

{ #category : 'primitives' }
ILScheduler >> signal: aSemaphore [

	| known |
	known := self semaphoreFor: aSemaphore.
	log note: #signals of: aSemaphore.
	log beVisible.
	active mix: 2.
	self signal: known by: active.
	self updateMachine
]

{ #category : 'primitives' }
ILScheduler >> signal: anILSemaphore by: anILProcess [

	| waiting |
	anILSemaphore learnFrom: anILProcess.
	anILProcess tick.
	anILSemaphore hasWaiters ifFalse: [
			self setSignals: anILSemaphore excessSignals + 1 of: anILSemaphore.
			^ self changed: anILSemaphore ].
	waiting := processes at: (self removeFirstOf: anILSemaphore list).
	self changed: anILSemaphore.
	waiting join: anILSemaphore clocks.
	self wake: waiting
]

{ #category : 'time' }
ILScheduler >> signalTimer [

	| known |
	known := self semaphoreFor: timerSemaphore.
	active ifNotNil: [ ^ self signal: known by: timer ].
	known hasWaiters ifFalse: [ ^ machine stop ].
	self removeFirstOf: known list.
	self changed: known.
	self transferTo: timer
]

{ #category : 'lists' }
ILScheduler >> sizeOf: aList [

	| count |
	count := 0.
	self processesOf: aList do: [ :each | count := count + 1 ].
	^ count
]

{ #category : 'processes' }
ILScheduler >> start: aProcess [
	"aProcess is the one that runs the whole test"

	main := self register: aProcess id: 4242.
	main beStarted.
	self transferTo: main
]

{ #category : 'time' }
ILScheduler >> startDelays [
	"The code under test uses a delay for the first time. Give it a scheduler of its own, of the class this image uses, whose process waits already"

	| process |
	delayScheduler := Delay scheduler class new.
	activeDelayIndex := delayScheduler class allInstVarNames indexOf: #activeDelay.
	process := [ delayScheduler runBackendLoopAtTimingPriority ] newProcess.
	process
		name: 'the scheduler of delays';
		priority: 80.
	timer := self register: process id: 80.
	timer
		label: 'timer';
		beStarted.
	self adoptDelayScheduler.
	delayScheduler
		instVarNamed: #runTimerEventLoop put: true;
		instVarNamed: #timerEventLoop put: process.
	self add: active process toStartOf: self readyList.
	self transferTo: timer.
	^ delayScheduler
]

{ #category : 'deciding' }
ILScheduler >> stateKey [
	"Two states with the same key go on in the same way. It covers the past of each process, the semaphores, and who is next"

	| key |
	key := self pastKey.
	lists do: [ :list |
		(list instVarAt: 1) ifNotNil: [ self processesOf: list do: [ :each | key := ILProcess mix: key with: each id ] ] ].
	^ ILProcess mix: key with: active id
]

{ #category : 'accessing' }
ILScheduler >> strategy: aStrategy [

	strategy := aStrategy
]

{ #category : 'primitives' }
ILScheduler >> suspend: aProcess [
	"Answer the list where aProcess was, or nil when it was in none"

	| known list |
	list := aProcess instVarAt: 4.
	list ifNil: [ ^ nil ].
	known := self known: aProcess.
	log note: #suspends of: known name.
	log disturb: known.
	log beVisible.
	active mix: 7.
	(self remove: aProcess from: list) ifFalse: [ ^ nil ].
	aProcess instVarAt: 4 put: nil.
	semaphores do: [ :each |
			each list == list ifTrue: [
					self changed: each.
					list := each semaphore ] ].
	self updateMachine.
	^ list
]

{ #category : 'primitives' }
ILScheduler >> suspendActive [
	"The last thing a process does in its life is to suspend itself, with no sender left"

	| known |
	known := active.
	(log visible not and: [ machine context sender isNil ]) ifTrue: [ strategy ended: known ].
	log beVisible.
	known mix: 6.
	self switchToNext
]

{ #category : 'switching' }
ILScheduler >> switchToNext [
	"The active process cannot go on"

	| next |
	next := self nextReady.
	next ifNil: [ ^ self idle ].
	self transferTo: next.
	skips > 0
		ifTrue: [ skips := skips - 1 ]
		ifFalse: [ arrived := true ]
]

{ #category : 'deciding' }
ILScheduler >> take: choice of: others [
	"The processes before the one chosen each have to do one step: the virtual machine never interrupts a process that has just got its turn"

	trace add: ((ILSwitch point: machine points choice: choice code: machine compiledCode)
			 process: active label
			 step: self activeStep
			 target: ((self candidates at: choice)
					  ifNil: [ 'time' ]
					  ifNotNil: [ :process | process label ]);
			 yourself).
	choice > others ifTrue: [
		isInterrupting := true.
		^ self expireNextDelay ].
	skips := choice - 1.
	self preempt
]

{ #category : 'accessing' }
ILScheduler >> timer [
	"The process of the scheduler of delays, or nil when no delay was used"

	^ timer
]

{ #category : 'time' }
ILScheduler >> timerSemaphore: aSemaphore [

	timerSemaphore := aSemaphore
]

{ #category : 'accessing' }
ILScheduler >> trace [

	^ trace
]

{ #category : 'switching' }
ILScheduler >> transferTo: anILProcess [
	"While a process runs, the virtual machine keeps nil in its `suspendedContext`"

	| process |
	self leaveActive.
	active ifNotNil: [ active steps: self activeStep ].
	process := anILProcess process.
	process instVarAt: 4 put: nil.
	processor instVarAt: 2 put: process.
	observer ifNotNil: [ observer switchFrom: active to: anILProcess in: self ].
	isInterrupting := isExpiring := false.
	active := anILProcess.
	switchedAt := enteredAt := machine points.
	log current: anILProcess.
	machine resumeContext: (process instVarAt: 2).
	process instVarAt: 2 put: nil.
	self updateMachine
]

{ #category : 'deciding' }
ILScheduler >> updateMachine [
	"Tell the machine whether it has to stop at the places where processes can switch"

	machine
		logging: processes size > 1
		concurrent:
		(skips > 0 or: [ (self readyList instVarAt: 1) isNotNil or: [ self isTimerPending or: [ (active progressFor: log) isShared ] ] ])
]

{ #category : 'primitives' }
ILScheduler >> wait: aSemaphore [

	| known |
	known := self semaphoreFor: aSemaphore.
	log note: #'waits for' of: aSemaphore.
	log beVisible.
	active mix: 1.
	known excessSignals > 0 ifTrue: [
			self setSignals: known excessSignals - 1 of: known.
			self changed: known.
			^ active join: known clocks ].
	self add: active process toEndOf: known list.
	self changed: known.
	self switchToNext
]

{ #category : 'switching' }
ILScheduler >> wake: anILProcess [
	"anILProcess can go on. It does so at once if its priority is the higher one"

	anILProcess beStarted.
	anILProcess process priority <= active process priority ifTrue: [
		^ self add: anILProcess process toEndOf: (lists at: anILProcess process priority) ].
	self interruptActive.
	self transferTo: anILProcess
]

{ #category : 'primitives' }
ILScheduler >> yield [

	log note: #yields of: nil.
	log beVisible.
	active mix: 5.
	(self readyList instVarAt: 1) ifNil: [ ^ self ].
	strategy gaveWay: active.
	self add: active process toEndOf: self readyList.
	self switchToNext
]

{ #category : 'accessing' }
ILScheduler >> yields: aBoolean [
	"What `Smalltalk vm processPreemptionYields` says: whether an interrupted process goes to the back of its list"

	yields := aBoolean
]
