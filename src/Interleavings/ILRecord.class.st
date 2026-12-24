"
I hold the locations of one object used during a run. My `key` names the object in the same way in every run: it comes from the first process that used it, and from how many objects this process had used before.
"
Class {
	#name : 'ILRecord',
	#superclass : 'Object',
	#instVars : [
		'key',
		'locations'
	],
	#category : 'Interleavings-Memory',
	#package : 'Interleavings',
	#tag : 'Memory'
}

{ #category : 'instance creation' }
ILRecord class >> key: anInteger [

	^ self new
		  key: anInteger;
		  yourself
]

{ #category : 'accessing' }
ILRecord >> growTo: index [

	| grown |
	grown := Array new: (index max: locations size * 2).
	grown
		replaceFrom: 1
		to: locations size
		with: locations
		startingAt: 1.
	locations := grown
]

{ #category : 'accessing' }
ILRecord >> key: anInteger [

	key := anInteger.
	locations := #(  )
]

{ #category : 'accessing' }
ILRecord >> locationAt: index for: aLog [

	index > locations size ifTrue: [ self growTo: index ].
	^ (locations at: index) ifNil: [ locations at: index put: (aLog newLocation: (ILProcess mix: key with: index)) ]
]

{ #category : 'accessing' }
ILRecord >> read: index in: aLog [

	aLog readLocation: (self locationAt: index for: aLog)
]

{ #category : 'accessing' }
ILRecord >> write: index in: aLog [

	aLog writeLocation: (self locationAt: index for: aLog)
]
