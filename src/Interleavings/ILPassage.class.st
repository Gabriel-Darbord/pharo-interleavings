"
I am one time that a process came by an `ILGate` and lost its turn there. When real processes do the same again, the process yields when it comes by for the same time.

When the schedule says that a delay expires at this place, the process waits in a loop until those it wakes are awake. When it wakes none, because the process that wants to wait has not come so far, the loop goes on until the `time` of the simulation, in milliseconds.
"
Class {
	#name : 'ILPassage',
	#superclass : 'Object',
	#instVars : [
		'gate',
		'count',
		'awakened',
		'time'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'instance creation' }
ILPassage class >> gate: aGate count: anInteger [
	^ self new
		  gate: aGate count: anInteger;
		  yourself
]

{ #category : 'settings' }
ILPassage >> expireDelay [
	"What happens here is that time goes by"

	time := 0.
	awakened := OrderedCollection new
]

{ #category : 'accessing' }
ILPassage >> gate [
	^ gate
]

{ #category : 'initialization' }
ILPassage >> gate: aGate count: anInteger [
	gate := aGate.
	count := anInteger
]

{ #category : 'running' }
ILPassage >> holdUpIn: aNativeRun [
	time ifNil: [ ^ Processor yield ].
	awakened ifEmpty: [ ^ aNativeRun waitUntil: time ].
	aNativeRun waitUntilAwake: awakened
]

{ #category : 'testing' }
ILPassage >> isAt: aNumber count: anInteger [
	^ gate number = aNumber and: [ count = anInteger ]
]

{ #category : 'settings' }
ILPassage >> time: milliseconds [
	time := milliseconds
]

{ #category : 'settings' }
ILPassage >> wakes: aLabel [
	awakened add: aLabel
]
