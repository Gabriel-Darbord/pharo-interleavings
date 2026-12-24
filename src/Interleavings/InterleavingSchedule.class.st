"
I am the order in which the processes of a test ran: the places where one was interrupted and another one went on. Everything between two switches follows from the rules of Pharo.

I print as an expression that makes me again, to be kept in a test:

```smalltalk
InterleavingSchedule fromArray: #( #( '1' 7 '2' 'Account>>#balance:' ) )
```

Each element holds the process that was interrupted, how many steps it had made, the process that went on, and the method that was interrupted. The main process is `main`, those it makes are `1`, `2` and so on, and those that `2` makes are `2.1`, `2.2`. When the other process is `time`, a delay expired.

A schedule belongs to the code it was found with: when that has changed, `replay:of:` signals an `InterleavingMismatch`.
"
Class {
	#name : 'InterleavingSchedule',
	#superclass : 'Object',
	#instVars : [
		'switches'
	],
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'instance creation' }
InterleavingSchedule class >> fromArray: anArray [
	^ self switches: (anArray collect: [ :each | ILSwitch fromArray: each ])
]

{ #category : 'instance creation' }
InterleavingSchedule class >> switches: aCollection [
	^ self new
		  switches: aCollection asArray;
		  yourself
]

{ #category : 'comparing' }
InterleavingSchedule >> = anObject [
	self == anObject ifTrue: [ ^ true ].
	^ self species == anObject species and: [ switches = anObject switches ]
]

{ #category : 'accessing' }
InterleavingSchedule >> asArray [
	^ switches collect: [ :each | each asArray ]
]

{ #category : 'comparing' }
InterleavingSchedule >> hash [
	^ switches hash
]

{ #category : 'accessing' }
InterleavingSchedule >> isEmpty [
	^ switches isEmpty
]

{ #category : 'printing' }
InterleavingSchedule >> printOn: aStream [
	aStream
		<< self class name;
		<< ' fromArray: ';
		print: self asArray
]

{ #category : 'accessing' }
InterleavingSchedule >> size [
	"How many times a process is interrupted"

	^ switches size
]

{ #category : 'accessing' }
InterleavingSchedule >> switches [
	^ switches
]

{ #category : 'accessing' }
InterleavingSchedule >> switches: anArray [
	switches := anArray
]
