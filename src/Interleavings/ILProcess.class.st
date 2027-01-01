"
I am what the library knows about one process of a run.

- `id` names the process in the same way in every run: it comes from the process that started it and from how many it had started before.
- `hash` stands for all that the process has read and written so far and that others could see. Two runs that give a process the same hash gave it the same past.
- `clocks` is a vector clock. It says which steps of the other processes are known to come before what I do now.
"
Class {
	#name : 'ILProcess',
	#superclass : 'Object',
	#instVars : [
		'process',
		'id',
		'index',
		'clocks',
		'hash',
		'idle',
		'children',
		'ended',
		'started',
		'progress',
		'rereads',
		'record',
		'recordCount',
		'lastReads',
		'label',
		'steps',
		'stands',
		'births'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'hashing' }
ILProcess class >> add: first to: second [
	"A sum does not depend on the order in which its parts come"

	^ first + second bitAnd: 16r3FFFFFFFFFFFFFF
]

{ #category : 'clocks' }
ILProcess class >> join: anArray to: clocks [
	"Answer clocks, or a longer copy of it, where each number is the greater of the two"

	| joined |
	joined := anArray size > clocks size
		          ifTrue: [
				          (Array new: anArray size withAll: 0)
					          replaceFrom: 1
					          to: clocks size
					          with: clocks
					          startingAt: 1;
					          yourself ]
		          ifFalse: [ clocks ].
	1 to: anArray size do: [ :each | (anArray at: each) > (joined at: each) ifTrue: [ joined at: each put: (anArray at: each) ] ].
	^ joined
]

{ #category : 'accessing' }
ILProcess class >> label: anInteger of: aLabel [
	"The processes that the main one makes are 1, 2 and so on, and those that 2 makes are 2.1, 2.2"

	^ aLabel = 'main'
		  ifTrue: [ anInteger printString ]
		  ifFalse: [ '{1}.{2}' format: {
					  aLabel.
					  anInteger } ]
]

{ #category : 'hashing' }
ILProcess class >> mix: first with: second [
	"Answer a number of 58 bits, always a small integer. Each half of each argument has a factor of its own"

	| mixed |
	mixed := ((first bitAnd: 16r1FFFFFFF) * 16r1F123BB5 bitXor: (first bitShift: -29) * 16r159A55E5) bitXor:
		         ((second bitAnd: 16r1FFFFFFF) * 16r1B56C4E9 bitXor: (second bitShift: -29) * 16r0D2D8E2B).
	^ (mixed bitXor: (mixed bitShift: -27)) + 1 bitAnd: 16r3FFFFFFFFFFFFFF
]

{ #category : 'hashing' }
ILProcess class >> on: aProcess id: anInteger index: anIndex [

	^ self new
		  setProcess: aProcess id: anInteger index: anIndex;
		  yourself
]

{ #category : 'changing' }
ILProcess >> beEnded [

	ended := true
]

{ #category : 'changing' }
ILProcess >> beStarted [

	started := true
]

{ #category : 'accessing' }
ILProcess >> clock [

	^ clocks at: index
]

{ #category : 'accessing' }
ILProcess >> clocks [

	^ clocks
]

{ #category : 'accessing' }
ILProcess >> context [
	^ process instVarAt: 2
]

{ #category : 'accessing' }
ILProcess >> hasEnded [

	^ ended
]

{ #category : 'accessing' }
ILProcess >> hasStarted [

	^ started
]

{ #category : 'comparing' }
ILProcess >> hash [

	^ hash
]

{ #category : 'accessing' }
ILProcess >> id [

	^ id
]

{ #category : 'accessing' }
ILProcess >> idle [
	"How many steps I made since the last one that others could see"

	^ idle
]

{ #category : 'accessing' }
ILProcess >> idle: anInteger [

	idle := anInteger
]

{ #category : 'accessing' }
ILProcess >> index [

	^ index
]

{ #category : 'accessing' }
ILProcess >> isLeft [
	"Whether I began and could still go on if somebody woke me up"

	| context |
	(started and: [ ended not ]) ifFalse: [ ^ false ].
	context := process instVarAt: 2.
	^ context isNotNil and: [ context isDead not ]
]

{ #category : 'accessing' }
ILProcess >> isNewRead: aLocation [
	"Whether aLocation was written since I read it last"

	| seen |
	seen := aLocation writeHash.
	(lastReads at: aLocation ifAbsent: [ nil ]) = seen ifTrue: [ ^ false ].
	lastReads at: aLocation put: seen.
	^ true
]

{ #category : 'accessing' }
ILProcess >> isReady [
	"Whether I wait for my turn only. I may then stand anywhere in my code"

	| list |
	list := process instVarAt: 4.
	^ list isNotNil and: [ (list isKindOf: Semaphore) not ]
]

{ #category : 'accessing' }
ILProcess >> isTurningAt: aContext [
	"Whether I am in a loop where I look again and again at what I know. I stand where I stood before, with the same values, or this has gone on for long"

	| stand |
	rereads <= 3 ifTrue: [ ^ false ].
	rereads > 30 ifTrue: [ ^ true ].
	stands ifNil: [ stands := Set new ].
	stand := self standAt: aContext.
	(stands includes: stand) ifTrue: [ ^ true ].
	stands add: stand.
	^ false
]

{ #category : 'accessing' }
ILProcess >> join: anArray [
	"What the owner of anArray knew, I know too"

	anArray ifNil: [ ^ self ].
	clocks := self class join: anArray to: clocks
]

{ #category : 'accessing' }
ILProcess >> knows: anILProcess at: aClock [

	| other |
	other := anILProcess index.
	^ other <= clocks size and: [ (clocks at: other) >= aClock ]
]

{ #category : 'accessing' }
ILProcess >> knowsAll: anArray [

	anArray withIndexDo: [ :clock :other |
		clock > 0 ifTrue: [ (other <= clocks size and: [ (clocks at: other) >= clock ]) ifFalse: [ ^ false ] ] ].
	^ true
]

{ #category : 'accessing' }
ILProcess >> label [
	"Which process this is, the same in each run: `2` is the second one the test started, and `2.1` the first one started by that one"

	^ label
]

{ #category : 'accessing' }
ILProcess >> label: aString [
	label := aString
]

{ #category : 'accessing' }
ILProcess >> locationAt: slot for: aLog [

	^ (self recordFor: aLog) locationAt: slot for: aLog
]

{ #category : 'accessing' }
ILProcess >> mix: anInteger [
	"Something happened to me that others could notice, or that I learned from them"

	hash := self class mix: hash with: anInteger
]

{ #category : 'accessing' }
ILProcess >> name [
	"The name the test gave me, or my label. It is a copy, because a string that the run made is empty once the run is over"

	^ (process instVarNamed: #name) ifNil: [ 'process ' , label ] ifNotNil: [ :name | name asString copy ]
]

{ #category : 'initialization' }
ILProcess >> newChildFor: aProcess label: aString index: anInteger [
	^ (self class on: aProcess id: self nextChildId index: anInteger)
		  label: aString;
		  yourself
]

{ #category : 'initialization' }
ILProcess >> newChildLabel [
	"I make a process. It may never be started, and still counts"

	births := births + 1.
	^ self class label: births of: label
]

{ #category : 'accessing' }
ILProcess >> nextChildId [
	"The same in each run where I do the same"

	children := children + 1.
	^ self class mix: id with: children
]

{ #category : 'accessing' }
ILProcess >> nextKey [

	recordCount := recordCount + 1.
	^ self class mix: id with: recordCount + 1000000
]

{ #category : 'accessing' }
ILProcess >> note: aClock in: anArray [

	| noted |
	noted := anArray size < index
		         ifTrue: [
				         (Array new: index withAll: 0)
					         replaceFrom: 1
					         to: anArray size
					         with: anArray
					         startingAt: 1;
					         yourself ]
		         ifFalse: [ anArray ].
	noted at: index put: aClock.
	^ noted
]

{ #category : 'printing' }
ILProcess >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << self name asString << ')'
]

{ #category : 'accessing' }
ILProcess >> process [

	^ process
]

{ #category : 'accessing' }
ILProcess >> progressFor: aLog [
	"The location that stands for how far I am"

	^ progress ifNil: [ progress := aLog newLocation: (self class mix: id with: 77) ]
]

{ #category : 'accessing' }
ILProcess >> read: slot in: aLog [
	"The first, second and fourth variables of a process say where it stands: the next one in its list, its context and its list"

	(#( 1 2 4 ) includes: slot) ifTrue: [ ^ aLog observe: self ].
	(self recordFor: aLog) read: slot in: aLog
]

{ #category : 'accessing' }
ILProcess >> recordFor: aLog [

	^ record ifNil: [ record := ILRecord key: (self class mix: id with: 78) ]
]

{ #category : 'accessing' }
ILProcess >> rereads [
	"How many steps in a row I only read again what I knew"

	^ rereads
]

{ #category : 'accessing' }
ILProcess >> rereads: anInteger [
	"Once I learn something new, I may come again to where I stood"

	rereads := anInteger.
	anInteger = 0 ifTrue: [ stands := nil ]
]

{ #category : 'initialization' }
ILProcess >> setProcess: aProcess id: anInteger index: anIndex [
	process := aProcess.
	label := 'main'.
	id := anInteger.
	index := anIndex.
	hash := anInteger.
	clocks := Array new: anIndex withAll: 0.
	clocks at: anIndex put: 1.
	idle := children := births := recordCount := rereads := steps := 0.
	ended := started := false.
	lastReads := IdentityDictionary new
]

{ #category : 'accessing' }
ILProcess >> standAt: aContext [
	"A number for the place in the code and the values of its variables"

	| stand |
	stand := 0.
	ILFrame contextsFrom: aContext do: [ :context |
			stand := self class mix: stand with: (context pc ifNil: [ 0 ]).
			1 to: context stackPtr do: [ :each | stand := self class mix: stand with: (context at: each) identityHash ] ].
	^ stand
]

{ #category : 'accessing' }
ILProcess >> steps [
	"How many places where processes can switch I went through before I got my turn this time"

	^ steps
]

{ #category : 'accessing' }
ILProcess >> steps: anInteger [
	steps := anInteger
]

{ #category : 'changing' }
ILProcess >> tick [
	"What I do from now on is not known to those I told what I did before"

	clocks at: index put: (clocks at: index) + 1
]

{ #category : 'accessing' }
ILProcess >> waitsFor [
	"The list I am in, or nil"

	^ process instVarAt: 4
]

{ #category : 'accessing' }
ILProcess >> write: slot in: aLog [

	(#( 1 2 4 ) includes: slot) ifTrue: [ ^ aLog disturb: self ].
	(self recordFor: aLog) write: slot in: aLog
]
