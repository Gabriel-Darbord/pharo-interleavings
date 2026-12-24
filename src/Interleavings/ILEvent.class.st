"
I am one thing a process did that others could notice, such as ""reads balance of an ILAccountExample: 0"". My `frames` say in which line of code.
"
Class {
	#name : 'ILEvent',
	#superclass : 'Object',
	#instVars : [
		'verb',
		'object',
		'slot',
		'value',
		'frames',
		'name',
		'isDetail'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'instance creation' }
ILEvent class >> verb: aSymbol object: anObject slot: index context: aContext [
	"index is nil when this is not about one variable of anObject"

	^ self new
		  verb: aSymbol object: anObject slot: index context: aContext;
		  yourself
]

{ #category : 'initialization' }
ILEvent >> findDetail [
	"How the mutexes and queues of Pharo do their work says little about the test"

	^ self isInSystem and: [
		  slot isNil or: [ { Semaphore. Mutex. Monitor. Process. SharedQueue. AtomicSharedQueue. Delay } anySatisfy: [ :each | object isKindOf: each ] ] ]
]

{ #category : 'initialization' }
ILEvent >> findName: aContext [
	"The variables that a block shares with the method around it are elements of an array that has no name, so the source has to say"

	| node |
	slot <= object class instSize ifTrue: [
		(object isKindOf: Association) ifTrue: [ ^ object key asString ].
		^ (object class allInstVarNames at: slot) , ' of ' , (self nameOf: object) ].
	node := [ aContext sourceNodeExecuted ] on: Error do: [ nil ].
	node ifNotNil: [
		node isAssignment ifTrue: [ ^ node variable name ].
		node isVariable ifTrue: [ ^ node name ] ].
	^ object class isPointers
		  ifTrue: [ 'element {1} of {2}' format: { slot - object class instSize. self nameOf: object } ]
		  ifFalse: [ 'the contents of ' , (self nameOf: object) ]
]

{ #category : 'accessing' }
ILEvent >> frames [
	^ frames
]

{ #category : 'testing' }
ILEvent >> isDetail [
	^ isDetail
]

{ #category : 'testing' }
ILEvent >> isInSystem [
	^ frames size > 1
]

{ #category : 'testing' }
ILEvent >> isInTest [
	"Whether some line of the test made this happen, and not only Pharo or this library"

	^ frames last isSystem not
]

{ #category : 'accessing' }
ILEvent >> line [
	"The line of the test, or of the code it tests, that made this happen"

	^ frames last description
]

{ #category : 'printing' }
ILEvent >> nameOf: anObject [
	| className |
	className := anObject class name.
	^ (className first isVowel
		   ifTrue: [ 'an ' ]
		   ifFalse: [ 'a ' ]) , className
]

{ #category : 'printing' }
ILEvent >> print: anObject [
	"Only what prints itself without running code of the test"

	| isPlain |
	isPlain := anObject isNil or: [
		           anObject isNumber or: [ anObject isString or: [ anObject == true or: [ anObject == false or: [ anObject isCharacter ] ] ] ] ].
	^ isPlain
		  ifTrue: [ anObject printStringLimitedTo: 40 ]
		  ifFalse: [ self nameOf: anObject ]
]

{ #category : 'printing' }
ILEvent >> printOn: aStream [
	"A process is there with its name only"

	aStream << verb.
	object ifNil: [ ^ self ].
	aStream << ' '.
	slot ifNil: [
		^ aStream << (object isString
			   ifTrue: [ object ]
			   ifFalse: [ self nameOf: object ]) ].
	aStream << name.
	self isInSystem ifTrue: [ aStream << ' (in ' << frames first place << ')' ].
	aStream << ': ' << (value ifNil: [ '?' ])
]

{ #category : 'initialization' }
ILEvent >> settle [
	"What was written is there only once the process went on"

	(isDetail or: [ slot isNil ]) ifTrue: [ ^ self ].
	value := self print: (slot <= object class instSize
			          ifTrue: [ object instVarAt: slot ]
			          ifFalse: [
				          (object class isPointers and: [ slot - object class instSize <= object basicSize ])
					          ifTrue: [ object basicAt: slot - object class instSize ]
					          ifFalse: [ object ] ])
]

{ #category : 'initialization' }
ILEvent >> verb: aSymbol object: anObject slot: index context: aContext [
	verb := aSymbol.
	object := anObject.
	slot := index.
	frames := ILFrame framesOf: aContext.
	isDetail := self findDetail.
	(index isNil or: [ isDetail ]) ifFalse: [ name := self findName: aContext ]
]
