"
I am `circular_buffer_bad.c`. One thread writes the numbers 0 to 6 in a buffer, one reads them. Two flags say whose turn it is, and a thread whose turn it is not goes on to its next number. The reader expects the number of its own loop, which is wrong as soon as one of them misses a turn. `circular_buffer_ok.c` expects the number that was written.
"
Class {
	#name : 'ILCircularBufferProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'buffer',
		'first',
		'next',
		'bufferSize',
		'send',
		'receive',
		'value',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILCircularBufferProgram class >> ownBenchmarks [

	^ { (self benchmark: 'circular_buffer_bad' corrected: 'circular_buffer_ok') }
]

{ #category : 'buffer' }
ILCircularBufferProgram >> add: anInteger [
	"Answer -1 when there is no room"

	self next < bufferSize ifFalse: [ ^ -1 ].
	buffer at: self next + 1 put: anInteger.
	self next: self next + 1 \\ bufferSize.
	^ anInteger
]

{ #category : 'accessing' }
ILCircularBufferProgram >> first [

	^ first
]

{ #category : 'accessing' }
ILCircularBufferProgram >> first: anInteger [

	first := anInteger
]

{ #category : 'initialization' }
ILCircularBufferProgram >> initialize [

	super initialize.
	bufferSize := 10.
	buffer := Array new: bufferSize withAll: 0.
	first := next := value := 0.
	send := true.
	receive := false.
	mutex := ILLock new
]

{ #category : 'accessing' }
ILCircularBufferProgram >> next [

	^ next
]

{ #category : 'accessing' }
ILCircularBufferProgram >> next: anInteger [

	next := anInteger
]

{ #category : 'threads' }
ILCircularBufferProgram >> readExpecting: aBlock [

	0 to: 6 do: [ :index |
			mutex lock.
			self receive ifTrue: [
					self assert: self remove = (aBlock value: index).
					self receive: false.
					self send: true ].
			mutex unlock ]
]

{ #category : 'accessing' }
ILCircularBufferProgram >> receive [

	^ receive
]

{ #category : 'accessing' }
ILCircularBufferProgram >> receive: aBoolean [

	receive := aBoolean
]

{ #category : 'buffer' }
ILCircularBufferProgram >> remove [
	"Answer -1 when there is nothing"

	(self next > 0 and: [ self first < bufferSize ]) ifFalse: [ ^ -1 ].
	self first: self first + 1.
	^ buffer at: self first
]

{ #category : 'running' }
ILCircularBufferProgram >> run [

	{
		[ self write ].
		[ self readExpecting: [ :index | index ] ] } inParallel
]

{ #category : 'running' }
ILCircularBufferProgram >> runCorrected [

	{
		[ self write ].
		[ self readExpecting: [ :index | self value ] ] } inParallel
]

{ #category : 'accessing' }
ILCircularBufferProgram >> send [

	^ send
]

{ #category : 'accessing' }
ILCircularBufferProgram >> send: aBoolean [

	send := aBoolean
]

{ #category : 'accessing' }
ILCircularBufferProgram >> value [

	^ value
]

{ #category : 'accessing' }
ILCircularBufferProgram >> value: anInteger [

	value := anInteger
]

{ #category : 'threads' }
ILCircularBufferProgram >> write [

	0 to: 6 do: [ :index |
			mutex lock.
			self send ifTrue: [
					self assert: (self add: index) = index.
					self value: index.
					self send: false.
					self receive: true ].
			mutex unlock ]
]
