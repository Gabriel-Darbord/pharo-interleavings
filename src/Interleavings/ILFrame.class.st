"
I say where a process is: a method, and the code it is about to run there. I keep this as it was when I was made, because the context itself goes on.

```smalltalk
(ILFrame on: thisContext) description
```
"
Class {
	#name : 'ILFrame',
	#superclass : 'Object',
	#instVars : [
		'method',
		'code',
		'receiver',
		'line',
		'compiled'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'instance creation' }
ILFrame class >> framesOf: aContext [
	"The place where aContext stands. When this is in the code of Pharo itself, the first of its senders that is not comes next"

	| frames caller |
	aContext ifNil: [ ^ #(  ) ].
	frames := OrderedCollection with: (self on: aContext).
	caller := aContext.
	[ caller isNotNil and: [ self isSystem: caller ] ] whileTrue: [ caller := caller sender ].
	(caller isNil or: [ caller == aContext ]) ifFalse: [ frames add: (self on: caller) ].
	^ frames
]

{ #category : 'testing' }
ILFrame class >> isSystem: aContext [
	^ self isSystemCode: aContext compiledCode
]

{ #category : 'testing' }
ILFrame class >> isSystemCode: aCompiledCode [
	"Whether the code belongs to Pharo, or to this library"

	| package |
	package := aCompiledCode method package ifNil: [ ^ false ].
	package name = 'Interleavings' ifTrue: [ ^ true ].
	^ #( 'Kernel' 'Collections' 'System' 'Announcements' 'InterruptedDelay' 'SUnit' ) anySatisfy: [ :each | package name beginsWith: each ]
]

{ #category : 'instance creation' }
ILFrame class >> on: aContext [
	^ self new
		  setContext: aContext;
		  yourself
]

{ #category : 'printing' }
ILFrame class >> placeOf: aCompiledCode [
	"Such as `[] in Account>>#deposit:`"

	^ aCompiledCode isCompiledBlock
		  ifTrue: [ '[] in ' , aCompiledCode method printString ]
		  ifFalse: [ aCompiledCode printString ]
]

{ #category : 'accessing' }
ILFrame >> code [
	"The code that is about to run, on one line, or an empty string when there is no source"

	^ code
]

{ #category : 'printing' }
ILFrame >> description [
	^ code isEmpty
		  ifTrue: [ self place ]
		  ifFalse: [
			  String streamContents: [ :stream |
				  stream << self place << ', line ' << line printString << ': ' << code ] ]
]

{ #category : 'initialization' }
ILFrame >> findCode: aContext [
	"The whole statement when it fits on one line, else the message or the variable alone"

	| node statement |
	code := ''.
	line := 0.
	node := [ aContext sourceNodeExecuted ] on: Error do: [ ^ self ].
	node ifNil: [ ^ self ].
	node isMethod ifTrue: [ ^ self ].
	line := (method sourceCode copyFrom: 1 to: (node start min: method sourceCode size)) lines size.
	statement := node statementNode.
	code := self oneLineOf: (((statement isKindOf: node class) or: [ statement isNil or: [ statement sourceCode size > 100 or: [ statement sourceCode includes: Character cr ] ] ])
			         ifTrue: [ node ]
			         ifFalse: [ statement ])
]

{ #category : 'testing' }
ILFrame >> isSystem [
	^ self class isSystemCode: compiled
]

{ #category : 'accessing' }
ILFrame >> line [
	^ line
]

{ #category : 'accessing' }
ILFrame >> method [
	^ method
]

{ #category : 'initialization' }
ILFrame >> oneLineOf: aNode [
	| text |
	text := aNode sourceCode copyWithRegex: '\s+' matchesReplacedWith: ' '.
	^ text size > 100
		  ifTrue: [ (text first: 97) , '...' ]
		  ifFalse: [ text ]
]

{ #category : 'printing' }
ILFrame >> place [
	"Such as `[] in Account>>#deposit:`"

	^ self class placeOf: compiled
]

{ #category : 'printing' }
ILFrame >> printOn: aStream [
	aStream << self description
]

{ #category : 'accessing' }
ILFrame >> receiver [
	^ receiver
]

{ #category : 'initialization' }
ILFrame >> setContext: aContext [
	compiled := aContext compiledCode.
	method := compiled method.
	receiver := aContext receiver.
	self findCode: aContext
]
