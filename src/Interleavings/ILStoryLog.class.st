"
I also tell an `ILStory` what the processes read and write that others use too.
"
Class {
	#name : 'ILStoryLog',
	#superclass : 'ILAccessLog',
	#instVars : [
		'story',
		'machine'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'recording' }
ILStoryLog >> note: verb of: anObject [
	story add: (ILEvent verb: verb object: anObject slot: nil context: machine suspendContext)
]

{ #category : 'recording' }
ILStoryLog >> read: anObject slot: index [
	super read: anObject slot: index.
	self tell: #reads of: anObject slot: index
]

{ #category : 'recording' }
ILStoryLog >> story: aStory machine: aMachine [
	story := aStory.
	machine := aMachine
]

{ #category : 'recording' }
ILStoryLog >> tell: verb of: anObject slot: index [
	"How Pharo itself keeps the time is not part of the story"

	anObject class == Delay scheduler class ifTrue: [ ^ self ].
	((self recordOf: anObject) locationAt: index for: self) isShared ifFalse: [ ^ self ].
	story add: (ILEvent
			 verb: verb
			 object: anObject
			 slot: index
			 context: machine suspendContext)
]

{ #category : 'recording' }
ILStoryLog >> write: anObject slot: index [
	super write: anObject slot: index.
	self tell: #writes of: anObject slot: index
]
