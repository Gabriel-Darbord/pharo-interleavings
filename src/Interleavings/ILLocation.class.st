"
I am one variable of one object, or one element of a collection, during a run.

While a single process uses me, or several one after the other in an order that something else imposes, I only remember who came last. Once two processes used me with nothing between them, and one of them wrote, I am `shared`: from then on the order of those who use me makes a difference, and the library tries both.
"
Class {
	#name : 'ILLocation',
	#superclass : 'Object',
	#instVars : [
		'key',
		'shared',
		'writer',
		'writeClock',
		'reader',
		'readClock',
		'readClocks',
		'writeHash',
		'writeClocks'
	],
	#category : 'Interleavings-Memory',
	#package : 'Interleavings',
	#tag : 'Memory'
}

{ #category : 'accessing' }
ILLocation >> areReadsKnownBy: anILProcess [
	"Whether all who read me since my last write did it before what anILProcess does now, whatever the schedule"

	(reader isNil or: [ reader == anILProcess or: [ anILProcess knows: reader at: readClock ] ]) ifFalse: [ ^ false ].
	^ readClocks isNil or: [ anILProcess knowsAll: readClocks ]
]

{ #category : 'accessing' }
ILLocation >> beShared [

	shared := true
]

{ #category : 'accessing' }
ILLocation >> isShared [

	^ shared
]

{ #category : 'accessing' }
ILLocation >> isWriteKnownBy: anILProcess [
	"Whether my last write comes before what anILProcess does now, whatever the schedule"

	^ writer isNil or: [ writer == anILProcess or: [ anILProcess knows: writer at: writeClock ] ]
]

{ #category : 'accessing' }
ILLocation >> key [

	^ key
]

{ #category : 'accessing' }
ILLocation >> key: anInteger shared: aBoolean [

	key := anInteger.
	shared := aBoolean.
	writeHash := 0
]

{ #category : 'accessing' }
ILLocation >> readBy: anILProcess [
	"One reader is enough to remember as long as the next one is known to come after it"

	(reader isNil or: [ reader == anILProcess or: [ anILProcess knows: reader at: readClock ] ]) ifFalse: [
			readClocks ifNil: [ readClocks := #(  ) ].
			readClocks := reader note: readClock in: readClocks ].
	reader := anILProcess.
	readClock := anILProcess clock
]

{ #category : 'accessing' }
ILLocation >> sharedWriteBy: anILProcess [

	writer := anILProcess.
	writeHash := anILProcess hash.
	writeClocks := anILProcess clocks copy
]

{ #category : 'accessing' }
ILLocation >> writeClocks [

	^ writeClocks
]

{ #category : 'accessing' }
ILLocation >> writeHash [
	"The past of the process that wrote me last, as it was then"

	^ writeHash
]

{ #category : 'accessing' }
ILLocation >> writer [

	^ writer
]

{ #category : 'accessing' }
ILLocation >> writtenBy: anILProcess [

	writer := anILProcess.
	writeClock := anILProcess clock.
	writeHash := anILProcess hash.
	reader := readClocks := nil
]
