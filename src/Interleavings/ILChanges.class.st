"
I remember what a run writes, and put it back when the run is over.

Each run therefore starts from the same objects, also when the code under test keeps something in a class variable, and nothing of the image stays changed. A value that something else has changed in the meantime is left as it is.

I hold four things for each write: the object, the index, the value before and the value after. The index is negative for an element that is not an object, such as a byte.
"
Class {
	#name : 'ILChanges',
	#superclass : 'Object',
	#instVars : [
		'entries',
		'size'
	],
	#category : 'Interleavings-Memory',
	#package : 'Interleavings',
	#tag : 'Memory'
}

{ #category : 'initialization' }
ILChanges >> initialize [

	super initialize.
	entries := Array new: 256.
	size := 0
]

{ #category : 'recording' }
ILChanges >> object: anObject element: index from: old to: new [
	"For the elements of an object that holds no objects, such as a string"

	self
		object: anObject
		slot: index negated
		from: old
		to: new
]

{ #category : 'recording' }
ILChanges >> object: anObject slot: index from: old to: new [
	"index counts the variables of anObject, then its elements"

	old == new ifTrue: [ ^ self ].
	size + 4 > entries size ifTrue: [ entries := entries , (Array new: entries size) ].
	entries
		at: size + 1 put: anObject;
		at: size + 2 put: index;
		at: size + 3 put: old;
		at: size + 4 put: new.
	size := size + 4
]

{ #category : 'recording' }
ILChanges >> undo [
	"Put back every value that is still the one the run wrote"

	[ size > 0 ] whileTrue: [
			size := size - 4.
			self
				undo: (entries at: size + 1)
				slot: (entries at: size + 2)
				from: (entries at: size + 3)
				to: (entries at: size + 4).
			entries
				at: size + 1 put: nil;
				at: size + 3 put: nil;
				at: size + 4 put: nil ]
]

{ #category : 'recording' }
ILChanges >> undo: anObject slot: index from: old to: new [

	index > 0 ifTrue: [
		^ (thisContext object: anObject instVarAt: index) == new ifTrue: [ thisContext object: anObject instVarAt: index put: old ] ].
	index < 0 ifTrue: [ ^ (anObject basicAt: index negated) = new ifTrue: [ anObject basicAt: index negated put: old ] ].
	anObject value: old
]
