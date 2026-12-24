"
I tell a run as the turns of its processes, one after the other: which lines of the code under test each one ran, what it read and wrote there that others use too, and where it stopped.

I am the observer of an `ILScheduler`, and an `ILStoryLog` tells me what happens.
"
Class {
	#name : 'ILStory',
	#superclass : 'Object',
	#instVars : [
		'turns',
		'turn'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'telling' }
ILStory >> add: anILEvent [
	turn ifNotNil: [ turn add: anILEvent ]
]

{ #category : 'telling' }
ILStory >> endOf: anILProcess in: aScheduler [
	"Why anILProcess does not go on"

	| frames |
	anILProcess hasEnded ifTrue: [ ^ 'ends' ].
	frames := ILFrame framesOf: anILProcess context.
	(anILProcess waitsFor isKindOf: Semaphore) ifTrue: [ ^ 'waits, in ' , frames last description ].
	aScheduler isInterrupting ifTrue: [ turn beInterrupted ].
	^ String streamContents: [ :stream |
		  stream << (aScheduler isInterrupting
				   ifTrue: [ 'IS INTERRUPTED before ' ]
				   ifFalse: [ 'stops before ' ]).
		  frames do: [ :each | stream << each description ] separatedBy: [ stream << ', called from ' ] ]
]

{ #category : 'telling' }
ILStory >> finish: aRun [
	| active |
	active := aRun scheduler active.
	active ifNotNil: [
		turn end: ((#( assertion error ) includes: (aRun failure ifNotNil: [ :failure | failure kind ]))
				 ifTrue: [ 'FAILS: ' , aRun failure text lines first ]
				 ifFalse: [ self endOf: active in: aRun scheduler ]) ].
	self tidy: aRun scheduler timer
]

{ #category : 'initialization' }
ILStory >> initialize [
	super initialize.
	turns := OrderedCollection new
]

{ #category : 'printing' }
ILStory >> printOn: aStream [
	turns do: [ :each | aStream print: each ] separatedBy: [ aStream lf ]
]

{ #category : 'telling' }
ILStory >> switchFrom: anILProcess to: another in: aScheduler [
	"There is no process to leave when all of them waited. The last turn then ended with a wait"

	| left |
	left := anILProcess ifNil: [ turn ifNotNil: [ turn process ] ].
	left ifNotNil: [ turn end: (self endOf: left in: aScheduler) ].
	turn := turns add: (ILTurn new
			         process: another;
			         yourself).
	aScheduler isExpiring ifTrue: [ turn beTime ]
]

{ #category : 'telling' }
ILStory >> tidy: aTimer [
	"How Pharo itself keeps the time is not part of the story"

	| kept |
	kept := OrderedCollection new.
	turns do: [ :each |
		(each process ~~ aTimer or: [ each isTime ]) ifTrue: [
			(kept isNotEmpty and: [ kept last isInterrupted not and: [ kept last process == each process ] ])
				ifTrue: [ kept last continue: each ]
				ifFalse: [ kept add: each ] ] ].
	turns := kept
]

{ #category : 'accessing' }
ILStory >> turns [
	^ turns
]
