"
I am what the library knows about one semaphore of a run.

The processes that wait are in `list`. This is the semaphore itself when the run made it. For a semaphore made outside, it is another one that nobody else knows: the virtual machine must never find a process of a run in a list it can signal.
"
Class {
	#name : 'ILSemaphore',
	#superclass : 'Object',
	#instVars : [
		'semaphore',
		'list',
		'id',
		'clocks',
		'hash'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'accessing' }
ILSemaphore >> clocks [

	^ clocks
]

{ #category : 'accessing' }
ILSemaphore >> excessSignals [

	^ semaphore instVarAt: 3
]

{ #category : 'accessing' }
ILSemaphore >> hasWaiters [

	^ (list instVarAt: 1) isNotNil
]

{ #category : 'comparing' }
ILSemaphore >> hash [
	"Stands for the state I am in: my signals, and who waits, in order"

	^ hash
]

{ #category : 'accessing' }
ILSemaphore >> hash: anInteger [

	hash := anInteger
]

{ #category : 'accessing' }
ILSemaphore >> id [

	^ id
]

{ #category : 'accessing' }
ILSemaphore >> isOutside [

	^ semaphore ~~ list
]

{ #category : 'accessing' }
ILSemaphore >> learnFrom: anILProcess [
	"Whoever gets through me later knows what anILProcess knows now"

	clocks := ILProcess join: anILProcess clocks to: clocks
]

{ #category : 'accessing' }
ILSemaphore >> list [
	"Where the processes wait that wait for me"

	^ list
]

{ #category : 'accessing' }
ILSemaphore >> semaphore [

	^ semaphore
]

{ #category : 'accessing' }
ILSemaphore >> semaphore: aSemaphore list: aList id: anInteger [

	semaphore := aSemaphore.
	list := aList.
	id := anInteger.
	clocks := #(  ).
	hash := 0
]
