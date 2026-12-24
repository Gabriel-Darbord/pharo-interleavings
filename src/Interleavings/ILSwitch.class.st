"
I am one decision of a schedule: at the place number `point` of the run where the virtual machine could switch processes, it does.

`choice` says how. 1 gives the turn to the first process of the list, 2 to the second one after the first has made one step, and so on. One more than the number of processes in the list means that the next delay expires now.

`place` names the method. It is there to notice that the code has changed since the schedule was found.
"
Class {
	#name : 'ILSwitch',
	#superclass : 'Object',
	#instVars : [
		'point',
		'choice',
		'place'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'instance creation' }
ILSwitch class >> point: anInteger choice: aChoice place: aString [

	^ self new
		  point: anInteger choice: aChoice place: aString;
		  yourself
]

{ #category : 'accessing' }
ILSwitch >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	^ self species == anObject species and: [ self asArray = anObject asArray ]
]

{ #category : 'accessing' }
ILSwitch >> asArray [

	^ {
		  point.
		  choice.
		  place }
]

{ #category : 'accessing' }
ILSwitch >> choice [

	^ choice
]

{ #category : 'accessing' }
ILSwitch >> hash [

	^ self asArray hash
]

{ #category : 'accessing' }
ILSwitch >> place [

	^ place
]

{ #category : 'accessing' }
ILSwitch >> point [

	^ point
]

{ #category : 'accessing' }
ILSwitch >> point: anInteger choice: aChoice place: aString [

	point := anInteger.
	choice := aChoice.
	place := aString
]

{ #category : 'accessing' }
ILSwitch >> printOn: aStream [

	aStream print: self asArray
]
