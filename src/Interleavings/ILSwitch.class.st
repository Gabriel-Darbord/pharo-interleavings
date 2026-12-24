"
I am one decision of a schedule: when `process` has made `step` steps, it is interrupted, and `target` goes on. A step is a place where the virtual machine could switch processes. When `target` is `time`, the next delay expires now.

`place` names the method in which this happens. It is there to notice that the code has changed since the schedule was found.

During a search I also hold the same decision as numbers, which are quicker to follow: the `point` counts the steps of the whole run, and the `choice` says which of the waiting processes goes on, 1 for the first one.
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

	^ self new
		  process: anArray first step: anArray second target: anArray third place: anArray fourth;
		  yourself
]

{ #category : 'instance creation' }
ILSwitch class >> point: anInteger choice: aChoice code: aCompiledCode [
	^ self new
		  point: anInteger choice: aChoice code: aCompiledCode;
		  yourself
]

{ #category : 'comparing' }
ILSwitch >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	^ self species == anObject species and: [ self asArray = anObject asArray ]
]

{ #category : 'accessing' }
ILSwitch >> asArray [
	^ { process. step. target. self place }
]

{ #category : 'accessing' }
ILSwitch >> choice [

	^ choice
]

{ #category : 'accessing' }
ILSwitch >> choiceIn: aScheduler [
	"Which choice gives the turn to my target, or 0 when it cannot have it"

	^ aScheduler candidates findFirst: [ :each |
		  target = (each
			   ifNil: [ 'time' ]
			   ifNotNil: [ each label ]) ]
]

{ #category : 'comparing' }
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
ILSwitch >> isDueIn: aScheduler [
	"Whether my process runs and has made its steps"

	^ aScheduler activeStep = step and: [ aScheduler active label = process ]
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

{ #category : 'printing' }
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
ILSwitch >> process: aString step: anInteger target: anotherString place: aPlace [
	self process: aString step: anInteger target: anotherString.
	place := aPlace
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
