"
I am what one process of a run did between the moment it got its turn and the moment it lost it. My `events` are instances of `ILEvent`. I keep the first ones and the last ones of a long turn.
"
Class {
	#name : 'ILTurn',
	#superclass : 'Object',
	#instVars : [
		'process',
		'events',
		'skipped',
		'end',
		'isInterrupted',
		'isTime',
		'name'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'accessing' }
ILTurn >> add: anILEvent [
	"The end of a turn says more than its middle"

	events ifNotEmpty: [ events last settle ].
	anILEvent isInTest ifFalse: [ ^ self ].
	events add: anILEvent.
	events size > 60 ifTrue: [
		events removeAt: 21.
		skipped := skipped + 1 ]
]

{ #category : 'changing' }
ILTurn >> beInterrupted [
	isInterrupted := true
]

{ #category : 'changing' }
ILTurn >> beTime [
	"The process of the delays got its turn because a delay is over"

	isTime := true
]

{ #category : 'accessing' }
ILTurn >> continue: anILTurn [
	"Nothing worth telling happened between this turn and the next one of the same process"

	events addAll: anILTurn events.
	skipped := skipped + anILTurn skipped.
	isInterrupted := anILTurn isInterrupted.
	end := anILTurn end
]

{ #category : 'accessing' }
ILTurn >> end [
	^ end
]

{ #category : 'accessing' }
ILTurn >> end: aString [
	"The name is looked up here, because what the run wrote is put back before anybody prints me"

	events ifNotEmpty: [ events last settle ].
	name := process name.
	end := aString
]

{ #category : 'accessing' }
ILTurn >> events [
	^ events
]

{ #category : 'initialization' }
ILTurn >> initialize [
	super initialize.
	events := OrderedCollection new.
	skipped := 0.
	isInterrupted := isTime := false
]

{ #category : 'testing' }
ILTurn >> isInterrupted [
	^ isInterrupted
]

{ #category : 'testing' }
ILTurn >> isTime [
	^ isTime
]

{ #category : 'printing' }
ILTurn >> printOn: aStream [
	"Each line of code once, then what it did"

	| line |
	isTime ifTrue: [ ^ aStream << 'A delay is over' ].
	aStream << name.
	events withIndexDo: [ :each :index |
		(skipped > 0 and: [ index = 21 ]) ifTrue: [
			aStream
				lf;
				<< ('    ({1} more)' format: { skipped }) ].
		each line = line ifFalse: [
			line := each line.
			aStream
				lf;
				<< '    ';
				<< line ].
		each isDetail ifFalse: [
			aStream
				lf;
				<< '        ';
				print: each ] ].
	aStream
		lf;
		<< '    ';
		<< end
]

{ #category : 'accessing' }
ILTurn >> process [
	^ process
]

{ #category : 'accessing' }
ILTurn >> process: anILProcess [
	process := anILProcess
]

{ #category : 'accessing' }
ILTurn >> skipped [
	^ skipped
]
