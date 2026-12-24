"
I am a place in a method where the virtual machine can switch processes: the beginning of a method or of a block, or the end of a loop. When a failure is confirmed by real processes, a copy of the method has a message there that holds them up.

- `code` is the method or the block, and `loop` is 0 for its beginning, or n for the end of its nth loop.
- `number` tells the gates of one schedule apart.

I also count how often each process came by in the simulation, because the message has to work at one of these times only.
"
Class {
	#name : 'ILGate',
	#superclass : 'Object',
	#instVars : [
		'code',
		'loop',
		'number',
		'passages'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'instance creation' }
ILGate class >> code: aCompiledCode loop: anInteger number: anotherInteger [
	^ self new
		  code: aCompiledCode loop: anInteger number: anotherInteger;
		  yourself
]

{ #category : 'accessing' }
ILGate >> code [
	^ code
]

{ #category : 'initialization' }
ILGate >> code: aCompiledCode loop: anInteger number: anotherInteger [
	code := aCompiledCode.
	loop := anInteger.
	number := anotherInteger
]

{ #category : 'counting' }
ILGate >> countPassageOf: aLabel [
	"Answer how many times the process of this label came by, this time included"

	^ passages at: aLabel put: (passages at: aLabel ifAbsent: [ 0 ]) + 1
]

{ #category : 'initialization' }
ILGate >> initialize [
	super initialize.
	passages := Dictionary new
]

{ #category : 'source' }
ILGate >> insertion [
	"The place in the source of the method, and the text to put there"

	| node text |
	text := 'ILNativeRun at: ' , number printString.
	node := code sourceNode.
	^ loop = 0
		  ifTrue: [ self insertionAtStartOf: node text: text ]
		  ifFalse: [ self insertionAtEndOf: (self loopsOf: node) text: text ]
]

{ #category : 'source' }
ILGate >> insertionAtEndOf: loops text: aString [
	"The virtual machine looks for interrupts after the last statement of the body. A loop such as `[ done ] whileFalse` gets a body"

	| node body |
	node := loops at: loop ifAbsent: [ InterleavingLimit signal: ('there is no loop number {1} in {2}' format: { loop. code printString }) ].
	node arguments ifEmpty: [
		node isInlineRepeat ifFalse: [ ^ node stop + 1 -> (': [ {1} ]' format: { aString }) ] ].
	body := node arguments
		        ifEmpty: [ node receiver ]
		        ifNotEmpty: [ :arguments | arguments last ].
	^ body body statements
		  ifEmpty: [ body stop -> aString ]
		  ifNotEmpty: [ :statements | statements last stop + 1 -> ('. ' , aString) ]
]

{ #category : 'source' }
ILGate >> insertionAtStartOf: aNode text: aString [
	"A block without statements answers nil, also when there is a gate in it"

	aNode body statements ifNotEmpty: [ :statements | ^ statements first start -> (aString , '. ') ].
	^ aNode isMethod
		  ifTrue: [ code method sourceCode size + 1 -> (' ' , aString) ]
		  ifFalse: [ aNode stop -> (aString , '. nil ') ]
]

{ #category : 'source' }
ILGate >> isLoop: aMessageNode [
	^ aMessageNode isInlineWhile or: [ aMessageNode isInlineRepeat or: [ aMessageNode isInlineToDo or: [ aMessageNode isInlineTimesRepeat ] ] ]
]

{ #category : 'source' }
ILGate >> loopsOf: aNode [
	"The loops that the compiler makes part of the code of aNode, in the order in which they end, which is the order of their jumps back. A block that is not part of it has loops of its own"

	| loops |
	loops := OrderedCollection new.
	aNode children do: [ :each |
		(each isBlock and: [ each isInlined not ]) ifFalse: [ loops addAll: (self loopsOf: each) ] ].
	(aNode isMessage and: [ self isLoop: aNode ]) ifTrue: [ loops add: aNode ].
	^ loops
]

{ #category : 'accessing' }
ILGate >> number [
	^ number
]

{ #category : 'printing' }
ILGate >> printOn: aStream [
	super printOn: aStream.
	aStream
		<< '(';
		print: number;
		<< ': ';
		<< (ILFrame placeOf: code).
	loop = 0 ifFalse: [ aStream << ', loop '; print: loop ].
	aStream << ')'
]
