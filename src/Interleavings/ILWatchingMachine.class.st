"
I can stop at one step of a run, before anything of this step is done. I also remember the last steps, to find out which one to stop at the next time.
"
Class {
	#name : 'ILWatchingMachine',
	#superclass : 'ILMachine',
	#instVars : [
		'senders',
		'stopPoint',
		'awaited',
		'switchCount',
		'isStopped'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'initialization' }
ILWatchingMachine >> initialize [
	super initialize.
	senders := Array new: self memory.
	stopPoint := switchCount := 0.
	isStopped := false
]

{ #category : 'accessing' }
ILWatchingMachine >> isStopped [
	"Whether the run came to the place where I have to stop"

	^ isStopped
]

{ #category : 'accessing' }
ILWatchingMachine >> lastPointWhere: aBlock [
	"The last step of the run for which aBlock is true of the context that sent the message, or nil"

	points to: (points - self memory + 1 max: 1) by: -1 do: [ :each |
		(senders at: each - 1 \\ self memory + 1) ifNotNil: [ :sender | (aBlock value: sender) ifTrue: [ ^ each ] ] ].
	^ nil
]

{ #category : 'accessing' }
ILWatchingMachine >> memory [
	"How many of the last steps I remember"

	^ 50000
]

{ #category : 'running' }
ILWatchingMachine >> resumeContext: aContext [
	super resumeContext: aContext.
	(awaited isNotNil and: [ scheduler trace size = switchCount and: [ scheduler active label = awaited ] ]) ifTrue: [ self stopHere ]
]

{ #category : 'accessing' }
ILWatchingMachine >> stopAt: aPoint [
	stopPoint := aPoint
]

{ #category : 'running' }
ILWatchingMachine >> stopHere [
	isStopped := true.
	self stop
]

{ #category : 'accessing' }
ILWatchingMachine >> stopWhen: aLabel goesOnAfter: anInteger [
	"Stop when the process of this label gets its turn after so many switches"

	awaited := aLabel.
	switchCount := anInteger
]

{ #category : 'running' }
ILWatchingMachine >> switchPoint [
	points + 1 = stopPoint ifTrue: [ ^ self stopHere ].
	senders at: points \\ self memory + 1 put: context sender.
	super switchPoint
]
