"
I am the scheduler of a run that is to be done again by real processes. I note each place where a process loses its turn without asking for it, and how many times it had come by there. The other switches happen in the same way in Pharo, because its rules are the same.

- `gates` are the places,
- `plan` holds for each process, by its label, an `ILPassage` for each time it lost its turn.
"
Class {
	#name : 'ILRecorder',
	#superclass : 'ILScheduler',
	#instVars : [
		'gates',
		'plan',
		'passage',
		'waking',
		'gateCount'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'deciding' }
ILRecorder >> atSwitchPoint [
	| gate |
	active == timer ifFalse: [ waking := nil ].
	gate := self gateHere.
	passage := ILPassage gate: gate count: (gate countPassageOf: active label).
	super atSwitchPoint.
	passage := nil
]

{ #category : 'accessing' }
ILRecorder >> duration [
	"How much time went by in the simulation, in milliseconds"

	^ clock - self class startOfTime // 1000
]

{ #category : 'time' }
ILRecorder >> expireNextDelay [
	"This also happens when no process can go on, and then real processes do the same"

	passage ifNil: [ ^ super expireNextDelay ].
	self holdUp.
	passage expireDelay.
	waking := passage.
	super expireNextDelay.
	waking time: self duration
]

{ #category : 'accessing' }
ILRecorder >> gateCount [
	^ gateCount
]

{ #category : 'deciding' }
ILRecorder >> gateHere [
	| code loops |
	code := machine compiledCode.
	loops := gates at: code ifAbsentPut: [ Dictionary new ].
	^ loops at: machine loopNumber ifAbsentPut: [
		  gateCount := gateCount + 1.
		  ILGate code: code loop: machine loopNumber number: gateCount ]
]

{ #category : 'deciding' }
ILRecorder >> holdUp [
	(plan at: active label ifAbsentPut: [ OrderedCollection new ]) add: passage
]

{ #category : 'initialization' }
ILRecorder >> initialize [
	super initialize.
	gates := IdentityDictionary new.
	gateCount := 0.
	plan := Dictionary new
]

{ #category : 'accessing' }
ILRecorder >> plan [
	^ plan
]

{ #category : 'switching' }
ILRecorder >> preempt [
	self holdUp.
	super preempt
]

{ #category : 'deciding' }
ILRecorder >> updateMachine [
	"A process may come by the same place more often than it can be interrupted there"

	machine logging: processes size > 1 concurrent: true
]

{ #category : 'accessing' }
ILRecorder >> usedGates [
	"The gates where some process has to be held up"

	| used |
	used := IdentitySet new.
	plan do: [ :passages | passages do: [ :each | used add: each gate ] ].
	^ used asArray
]

{ #category : 'switching' }
ILRecorder >> wake: anILProcess [
	(waking isNotNil and: [ active == timer ]) ifTrue: [ waking wakes: anILProcess label ].
	super wake: anILProcess
]
