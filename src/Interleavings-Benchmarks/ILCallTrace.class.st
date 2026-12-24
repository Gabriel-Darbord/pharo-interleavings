"
I am the `State` of `WorkStealQueueWithState.h`: for each thread, a stack of the functions it is in, with a number that says how far each has come.

My array of stacks grows when a thread first writes in it. Two threads that make it grow at the same time can lose the stack of one of them, which then fails. `threads:` gives me the threads. `makeRoom` makes the array long enough for all, which removes the bug.
"
Class {
	#name : 'ILCallTrace',
	#superclass : 'Object',
	#instVars : [
		'stacks',
		'threads'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'noting' }
ILCallTrace >> advance [
	"The active thread has done one step more of its operation"

	| record |
	self assert: self stack isNotEmpty.
	record := self stack last.
	record value: record value + 1
]

{ #category : 'noting' }
ILCallTrace >> enter: aSelector [
	"The active thread begins an operation"

	| index |
	index := self threadIndex.
	self stacks size < index ifTrue: [ self resizeTo: index ].
	(self stacks at: index) addLast: aSelector -> 0
]

{ #category : 'initialization' }
ILCallTrace >> initialize [

	super initialize.
	stacks := #(  )
]

{ #category : 'noting' }
ILCallTrace >> leave [

	self assert: self stack isNotEmpty.
	self stack removeLast
]

{ #category : 'accessing' }
ILCallTrace >> makeRoom [
	"With this, no thread makes my array grow"

	self resizeTo: threads size
]

{ #category : 'private' }
ILCallTrace >> resizeTo: anInteger [
	"Another thread can do the same before the new array is in its place"

	self stacks: ((1 to: anInteger) collect: [ :index | self stacks at: index ifAbsent: [ OrderedCollection new ] ])
]

{ #category : 'private' }
ILCallTrace >> stack [

	^ self stacks at: self threadIndex
]

{ #category : 'accessing' }
ILCallTrace >> stacks [

	^ stacks
]

{ #category : 'accessing' }
ILCallTrace >> stacks: anArray [

	stacks := anArray
]

{ #category : 'private' }
ILCallTrace >> threadIndex [

	^ threads identityIndexOf: Processor activeProcess
]

{ #category : 'initialization' }
ILCallTrace >> threads: aCollection [

	threads := aCollection
]
