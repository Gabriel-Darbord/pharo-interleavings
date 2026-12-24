"
I say what went wrong in a run. My `kind` is one of:

- `#assertion`: the block answered false, or an assertion failed;
- `#error`: nothing handled an exception, in any of the processes;
- `#deadlock`: the test itself waits, and nobody is left to wake it up;
- `#leftBehind`: the test ended, but a process it started waits for ever;
- `#endless`: the run did not end, because some process loops, or never gets its turn.

Two runs failed in the same way when their failures are equal.
"
Class {
	#name : 'InterleavingFailure',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'text',
		'processName',
		'place'
	],
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'instance creation' }
InterleavingFailure class >> causeOf: anException [
	"Pharo signals an UnhandledError about the exception that nothing handled"

	^ (anException isKindOf: UnhandledException)
		  ifTrue: [ anException exception ifNil: [ anException ] ]
		  ifFalse: [ anException ]
]

{ #category : 'instance creation' }
InterleavingFailure class >> kind: aSymbol text: aString process: aName place: aPlace [
	^ self new
		  kind: aSymbol text: aString process: aName place: aPlace;
		  yourself
]

{ #category : 'instance creation' }
InterleavingFailure class >> kindOf: anException [
	"SUnit says which exceptions stand for a failed or a skipped test"

	(anException isKindOf: AssertionFailure) ifTrue: [ ^ #assertion ].
	(anException isKindOf: TestResult failure) ifTrue: [ ^ #assertion ].
	(anException isKindOf: TestResult skip) ifTrue: [ ^ #skip ].
	^ #error
]

{ #category : 'instance creation' }
InterleavingFailure class >> ofException: anException process: aName [
	"Nothing handled anException in the process of this name"

	| cause kind |
	cause := self causeOf: anException.
	kind := self kindOf: cause.
	^ self
		  kind: kind
		  text: (kind = #assertion
				   ifTrue: [ 'An assertion failed: {1}' format: { (cause messageText ifNil: [ '' ]) } ]
				   ifFalse: [ 'Nothing handled {1}' format: { cause description } ])
		  process: aName
		  place: (cause signalerContext ifNotNil: [ :context | (ILFrame framesOf: context) last place ])
]

{ #category : 'comparing' }
InterleavingFailure >> = anObject [
	self == anObject ifTrue: [ ^ true ].
	^ self species == anObject species and: [ self asArray = anObject asArray ]
]

{ #category : 'accessing' }
InterleavingFailure >> asArray [
	^ { kind. text. processName. place }
]

{ #category : 'comparing' }
InterleavingFailure >> hash [
	^ self asArray hash
]

{ #category : 'testing' }
InterleavingFailure >> isLike: aFailure [
	"Whether both failed for the same reason, as far as one can say. The values an assertion prints may differ, but not the exception nor the place"

	^ kind = aFailure kind and: [ place = aFailure place and: [ kind ~= #error or: [ (text copyUpTo: $:) = (aFailure text copyUpTo: $:) ] ] ]
]

{ #category : 'accessing' }
InterleavingFailure >> kind [
	^ kind
]

{ #category : 'accessing' }
InterleavingFailure >> kind: aSymbol text: aString process: aName place: aPlace [
	kind := aSymbol.
	text := aString.
	processName := aName.
	place := aPlace
]

{ #category : 'accessing' }
InterleavingFailure >> place [
	"The method in which it happened"

	^ place
]

{ #category : 'printing' }
InterleavingFailure >> printOn: aStream [
	aStream << text
]

{ #category : 'accessing' }
InterleavingFailure >> processName [
	"The process in which it happened"

	^ processName
]

{ #category : 'accessing' }
InterleavingFailure >> text [
	"What happened, in one or several lines"

	^ text
]
