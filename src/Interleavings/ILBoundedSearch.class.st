"
I try all schedules, those with the fewest switches first.

A run follows the switches of a path, then makes no more. At each choice it meets after them I note one path for each switch it could have made there, to be tried later. When a run comes to a state that another one was in, it stops: what follows was seen, with as many switches left or more.

Most bugs need one or two switches at the right place, so this finds them early. Once all paths with a number of switches are tried, I can say so.
"
Class {
	#name : 'ILBoundedSearch',
	#superclass : 'ILSearch',
	#instVars : [
		'pending',
		'visited',
		'path',
		'switches',
		'index',
		'cost',
		'maxSwitches',
		'isBeyond',
		'branched',
		'brancher'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'deciding' }
ILBoundedSearch >> branchAmong: count in: aScheduler [
	"The path is over. Note the switches that could be made here, unless this state is known"

	| code |
	brancher := nil.
	(self isKnown: aScheduler) ifTrue: [
		aScheduler cutRun.
		^ 0 ].
	cost = maxSwitches ifTrue: [
		isBeyond := true.
		^ 0 ].
	pending size < (cost + 2) ifTrue: [ pending add: OrderedCollection new ].
	code := aScheduler code.
	1 to: count do: [ :choice |
		(pending at: cost + 2) add: (ILPath parent: path switch: (ILSwitch point: aScheduler point choice: choice code: code)) ].
	brancher := aScheduler active.
	branched := count.
	^ 0
]

{ #category : 'deciding' }
ILBoundedSearch >> chooseAmong: count in: aScheduler [
	| next |
	index > switches size ifTrue: [ ^ self branchAmong: count in: aScheduler ].
	next := switches at: index.
	next point = aScheduler point ifFalse: [ ^ 0 ].
	index := index + 1.
	((next isAt: aScheduler code) and: [ next choice <= count ]) ifFalse: [
		InterleavingMismatch signal: ('The test does not do the same thing each time: with the same schedule, step {1} was in {2}, and is now in {3}' format: {
				 next point.
				 next place.
				 aScheduler place }) ].
	^ next choice
]

{ #category : 'accessing' }
ILBoundedSearch >> completedSwitches [
	"All schedules with at most this many switches were tried. -1 when not even the one without any was"

	| next |
	next := pending findFirst: [ :each | each isNotEmpty ].
	^ next = 0
		  ifTrue: [ cost ]
		  ifFalse: [ next - 2 ]
]

{ #category : 'accessing' }
ILBoundedSearch >> coverage [
	| count text |
	self isComplete ifTrue: [ ^ 'all schedules' ].
	count := self completedSwitches.
	count < 0 ifTrue: [ ^ '{1} schedules' format: { schedules } ].
	text := count = 0
		        ifTrue: [ 'the schedule without any switch' ]
		        ifFalse: [
			        'all schedules with at most {1} switch{2}' format: {
					        count.
					        (count = 1
						         ifTrue: [ '' ]
						         ifFalse: [ 'es' ]) } ].
	^ cutsSpins
		  ifTrue: [ text , ' (a process that waits in a loop was interrupted in its first turns only)' ]
		  ifFalse: [ text ]
]

{ #category : 'deciding' }
ILBoundedSearch >> ended: anILProcess [
	"anILProcess is over, and did nothing that others could notice since the last choice. To switch there is the same as to switch now, and that comes next"

	brancher == anILProcess ifFalse: [ ^ self ].
	branched timesRepeat: [ (pending at: cost + 2) removeLast ].
	brancher := nil
]

{ #category : 'testing' }
ILBoundedSearch >> hasNext [
	^ pending anySatisfy: [ :bucket | bucket isNotEmpty ]
]

{ #category : 'initialization' }
ILBoundedSearch >> initialize [
	super initialize.
	self restart
]

{ #category : 'deciding' }
ILBoundedSearch >> insistsAt: aPoint [
	^ index <= switches size and: [ (switches at: index) point = aPoint ]
]

{ #category : 'testing' }
ILBoundedSearch >> isComplete [
	"Whether every schedule was tried"

	^ self hasNext not and: [ isBeyond not and: [ cutsSpins not ] ]
]

{ #category : 'deciding' }
ILBoundedSearch >> isKnown: aScheduler [
	"Whether a run was in this state before. A process that waits for its turn and has done fewer steps that nobody can notice can do all that one with more of them can, so the same state with fewer of them covers this one"

	| key steps known |
	key := aScheduler stateKey.
	steps := aScheduler idleSteps.
	known := visited at: key ifAbsent: [
		         visited at: key put: { steps }.
		         ^ false ].
	(known anySatisfy: [ :each | self steps: each areWithin: steps ]) ifTrue: [ ^ true ].
	visited at: key put: (known copyWith: steps).
	^ false
]

{ #category : 'accessing' }
ILBoundedSearch >> maxSwitches: anInteger [
	"Try no schedule with more switches than this. Without it, all are tried"

	maxSwitches := anInteger
]

{ #category : 'running' }
ILBoundedSearch >> prepareNext [
	| bucket |
	cost := (pending findFirst: [ :each | each isNotEmpty ]) - 1.
	bucket := pending at: cost + 1.
	path := bucket removeFirst.
	index := 1.
	brancher := nil.
	switches := path
		            ifNil: [ #(  ) ]
		            ifNotNil: [ path asSwitches: cost ]
]

{ #category : 'initialization' }
ILBoundedSearch >> restart [
	"Try everything from the beginning"

	pending := OrderedCollection with: (OrderedCollection with: nil).
	visited := Dictionary new.
	cost := 0.
	isBeyond := cutsSpins := false
]

{ #category : 'running' }
ILBoundedSearch >> shareMore [
	"What was not a choice before is one now, so begin again"

	self restart
]

{ #category : 'deciding' }
ILBoundedSearch >> steps: anArray areWithin: anotherArray [
	anArray with: anotherArray do: [ :a :b | a > b ifTrue: [ ^ false ] ].
	^ true
]
