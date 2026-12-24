"
I am `queue_bad.c`. One thread puts numbers in a queue and notes them in an array. The other takes them out and compares each with the number at the place of its own loop. Two flags say whose turn it is, and a thread whose turn it is not goes on to its next number, so the places no longer agree. In `queue_ok.c` each thread does all its work in one turn, with a queue twice as long.
"
Class {
	#name : 'ILQueueProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'size',
		'elements',
		'head',
		'tail',
		'amount',
		'stored',
		'enqueueFlag',
		'dequeueFlag',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILQueueProgram class >> ownBenchmarks [

	^ { (self benchmark: 'queue_bad' corrected: 'queue_ok') }
]

{ #category : 'accessing' }
ILQueueProgram >> amount [

	^ amount
]

{ #category : 'accessing' }
ILQueueProgram >> amount: anInteger [

	amount := anInteger
]

{ #category : 'queue' }
ILQueueProgram >> dequeue [

	| element |
	element := elements at: self head + 1.
	self amount: self amount - 1.
	self head: (self head = size
			 ifTrue: [ 1 ]
			 ifFalse: [ self head + 1 ]).
	^ element
]

{ #category : 'threads' }
ILQueueProgram >> dequeueAll [

	mutex lock.
	self dequeueFlag ifTrue: [
			1 to: size do: [ :index | self isEmpty ifFalse: [ self assert: self dequeue = (stored at: index) ] ].
			self dequeueFlag: false.
			self enqueueFlag: true ].
	mutex unlock
]

{ #category : 'accessing' }
ILQueueProgram >> dequeueFlag [

	^ dequeueFlag
]

{ #category : 'accessing' }
ILQueueProgram >> dequeueFlag: aBoolean [

	dequeueFlag := aBoolean
]

{ #category : 'threads' }
ILQueueProgram >> dequeueOneByOne [

	1 to: size do: [ :index |
			mutex lock.
			self dequeueFlag ifTrue: [
					self assert: self dequeue = (stored at: index).
					self dequeueFlag: false.
					self enqueueFlag: true ].
			mutex unlock ]
]

{ #category : 'queue' }
ILQueueProgram >> enqueue: anInteger [

	elements at: self tail + 1 put: anInteger.
	self amount: self amount + 1.
	self tail: (self tail = size
			 ifTrue: [ 1 ]
			 ifFalse: [ self tail + 1 ])
]

{ #category : 'threads' }
ILQueueProgram >> enqueueAll [

	mutex lock.
	self enqueueFlag ifTrue: [
			1 to: size do: [ :index |
					self enqueue: index.
					stored at: index put: index ].
			self enqueueFlag: false.
			self dequeueFlag: true ].
	mutex unlock
]

{ #category : 'accessing' }
ILQueueProgram >> enqueueFlag [

	^ enqueueFlag
]

{ #category : 'accessing' }
ILQueueProgram >> enqueueFlag: aBoolean [

	enqueueFlag := aBoolean
]

{ #category : 'threads' }
ILQueueProgram >> enqueueOneByOne [

	| value |
	value := 0.
	mutex lock.
	self enqueue: value.
	stored at: 1 put: value.
	self assert: self isEmpty not.
	mutex unlock.
	2 to: size do: [ :index |
			mutex lock.
			self enqueueFlag ifTrue: [
					value := value + 1.
					self enqueue: value.
					stored at: index put: value.
					self enqueueFlag: false.
					self dequeueFlag: true ].
			mutex unlock ]
]

{ #category : 'accessing' }
ILQueueProgram >> head [

	^ head
]

{ #category : 'accessing' }
ILQueueProgram >> head: anInteger [

	head := anInteger
]

{ #category : 'initialization' }
ILQueueProgram >> initialize [

	super initialize.
	head := tail := amount := 0.
	enqueueFlag := true.
	dequeueFlag := false.
	mutex := ILLock new
]

{ #category : 'queue' }
ILQueueProgram >> isEmpty [

	^ self head = self tail
]

{ #category : 'running' }
ILQueueProgram >> run [

	self size: 20.
	self assert: self isEmpty.
	{
		[ self enqueueOneByOne ].
		[ self dequeueOneByOne ] } inParallel
]

{ #category : 'running' }
ILQueueProgram >> runCorrected [

	self size: 40.
	self assert: self isEmpty.
	{
		[ self enqueueAll ].
		[ self dequeueAll ] } inParallel
]

{ #category : 'initialization' }
ILQueueProgram >> size: anInteger [

	size := anInteger.
	elements := Array new: size + 1 withAll: 0.
	stored := Array new: size withAll: 0
]

{ #category : 'accessing' }
ILQueueProgram >> tail [

	^ tail
]

{ #category : 'accessing' }
ILQueueProgram >> tail: anInteger [

	tail := anInteger
]
