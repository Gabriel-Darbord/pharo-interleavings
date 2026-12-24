"
I am the four work stealing queues of the directory `chess`: `WorkStealQueue`, `InterlockedWorkStealQueue`, `InterlockedWorkStealQueueWithState` and `StateWorkStealQueue`. Main pushes four items on a queue and pops them again, while two thieves try twice each to take one from the other end. In the end each item must have been handled exactly once.

- The first two use a queue that forgets to keep one place free, see `ILWorkStealingQueue`. They differ in their lock.
- The last two use a correct queue. It notes for each thread which functions are active, see `ILCallTrace`, and these notes have a bug of their own.

The number of thieves, where the files have a default of one or two, is that of `benchmarks/buggy.txt`: three threads with main.

SCTBench has no correct version. Ours has a correct queue, and makes room for the notes of all threads before they start.
"
Class {
	#name : 'ILWorkStealingProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'queue',
		'stealers',
		'attempts',
		'mixesPushesAndPops',
		'handled'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILWorkStealingProgram class >> ownBenchmarks [

	^ {
		  (self benchmark: 'WorkStealQueue' corrected: 'ours' new: [ self new queueClass: ILWorkStealingQueue ]).
		  (self benchmark: 'InterlockedWorkStealQueue' corrected: 'ours' new: [ self new queueClass: ILSpinningQueue ]).
		  (self benchmark: 'InterlockedWorkStealQueueWithState' corrected: 'ours' new: [ self new queueClass: ILTracedQueue ]).
		  (self benchmark: 'StateWorkStealQueue' corrected: 'ours' new: [ self new queueClass: ILTracedQueue; pushAllFirst ]) }
]

{ #category : 'threads' }
ILWorkStealingProgram >> handle: anItem [
	"Only one thread should come here for each item"

	anItem ifNotNil: [ handled at: anItem put: (handled at: anItem) + 1 ]
]

{ #category : 'initialization' }
ILWorkStealingProgram >> initialize [
	"The items are numbers, and `handled` counts how often each was handled"

	super initialize.
	handled := Array new: 4 withAll: 0.
	stealers := 2.
	attempts := 2.
	mixesPushesAndPops := true
]

{ #category : 'initialization' }
ILWorkStealingProgram >> pushAllFirst [

	mixesPushesAndPops := false
]

{ #category : 'threads' }
ILWorkStealingProgram >> pushAndPop [

	1 to: handled size by: 2 do: [ :item |
			queue push: item.
			queue push: item + 1.
			self handle: queue pop ].
	handled size // 2 timesRepeat: [ self handle: queue pop ]
]

{ #category : 'threads' }
ILWorkStealingProgram >> pushThenPop [

	1 to: handled size do: [ :item | queue push: item ].
	handled size timesRepeat: [ self handle: queue pop ]
]

{ #category : 'initialization' }
ILWorkStealingProgram >> queueClass: aClass [

	queue := aClass size: 2
]

{ #category : 'running' }
ILWorkStealingProgram >> run [

	queue forgetFreePlace.
	self runWith: [ ]
]

{ #category : 'running' }
ILWorkStealingProgram >> runCorrected [

	self runWith: [ queue makeRoom ]
]

{ #category : 'running' }
ILWorkStealingProgram >> runWith: aBlock [
	"The queue knows its threads before any of them starts"

	| done threads |
	done := Semaphore new.
	threads := (1 to: stealers) collect: [ :each |
			           [
				           self steal.
				           done signal ] newProcess ].
	queue threads: { Processor activeProcess } , threads.
	aBlock value.
	threads do: [ :each | each resume ].
	mixesPushesAndPops
		ifTrue: [ self pushAndPop ]
		ifFalse: [ self pushThenPop ].
	stealers timesRepeat: [ done wait ].
	handled do: [ :each | self assert: each = 1 ]
]

{ #category : 'threads' }
ILWorkStealingProgram >> steal [

	attempts timesRepeat: [ self handle: queue steal ]
]
