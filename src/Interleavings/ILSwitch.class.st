"
I am one decision of a schedule: at the place number `point` of the run where the virtual machine could switch processes, it does.

`choice` says how. 1 gives the turn to the first process of the list, 2 to the second one after the first has made one step, and so on. One more than the number of processes in the list means that the next delay expires now.

`place` names the method. It is there to notice that the code has changed since the schedule was found.

I also remember the same decision in another way, for `ILLooseReplay`: `process` was at its own place number `step`, and `target` got the turn. This still means something when an earlier switch of the schedule is left out.
"
Class {
	#name : 'ILSwitch',
	#superclass : 'Object',
	#instVars : [
		'point',
		'choice',
		'place',
		'code',
		'process',
		'step',
		'target'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'instance creation' }
ILSwitch class >> fromArray: anArray [
	"anArray holds what asArray answers"

	^ self point: anArray first choice: anArray second place: anArray third
]

{ #category : 'instance creation' }
ILSwitch class >> point: anInteger choice: aChoice code: aCompiledCode [
	^ self new
		  point: anInteger choice: aChoice code: aCompiledCode;
		  yourself
]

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
	^ { point. choice. self place }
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
ILSwitch >> isAt: aCompiledCode [
	^ code
		  ifNil: [ place = (ILFrame placeOf: aCompiledCode) ]
		  ifNotNil: [ code == aCompiledCode ]
]

{ #category : 'accessing' }
ILSwitch >> place [
	^ place ifNil: [ place := ILFrame placeOf: code ]
]

{ #category : 'accessing' }
ILSwitch >> point [

	^ point
]

{ #category : 'accessing' }
ILSwitch >> point: anInteger choice: aChoice code: aCompiledCode [
	point := anInteger.
	choice := aChoice.
	code := aCompiledCode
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

{ #category : 'accessing' }
ILSwitch >> process [
	^ process
]

{ #category : 'accessing' }
ILSwitch >> process: aString step: anInteger target: anotherString [
	process := aString.
	step := anInteger.
	target := anotherString
]

{ #category : 'accessing' }
ILSwitch >> step [
	^ step
]

{ #category : 'accessing' }
ILSwitch >> target [
	"The process that got the turn, or 'time' when a delay expired"

	^ target
]
