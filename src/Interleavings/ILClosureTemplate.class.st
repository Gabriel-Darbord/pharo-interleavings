"
I am one place in the code that makes a block: the compiled block, and where its receiver and its copied values come from.
"
Class {
	#name : 'ILClosureTemplate',
	#superclass : 'Object',
	#instVars : [
		'block',
		'numCopied',
		'receiverOnStack',
		'ignoresOuterContext'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'accessing' }
ILClosureTemplate >> block [

	^ block
]

{ #category : 'accessing' }
ILClosureTemplate >> block: aCompiledBlock [

	block := aCompiledBlock
]

{ #category : 'accessing' }
ILClosureTemplate >> ignoresOuterContext [

	^ ignoresOuterContext
]

{ #category : 'accessing' }
ILClosureTemplate >> ignoresOuterContext: aBoolean [

	ignoresOuterContext := aBoolean
]

{ #category : 'accessing' }
ILClosureTemplate >> numCopied [

	^ numCopied
]

{ #category : 'accessing' }
ILClosureTemplate >> numCopied: anInteger [

	numCopied := anInteger
]

{ #category : 'accessing' }
ILClosureTemplate >> receiverOnStack [

	^ receiverOnStack
]

{ #category : 'accessing' }
ILClosureTemplate >> receiverOnStack: aBoolean [

	receiverOnStack := aBoolean
]
