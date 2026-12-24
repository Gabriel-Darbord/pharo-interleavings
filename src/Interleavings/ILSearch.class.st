"
I choose the schedules of many runs of the same test, one after the other.

For each run, `prepareRun:` says whether there is still something to try, my superclass's messages decide during the run, and `endRun:` tells me how it went.

The places that several processes share are only known once a run went through them. I keep my own collection of them, so that what I choose depends on nothing but the test and me.
"
Class {
	#name : 'ILSearch',
	#superclass : 'ILStrategy',
	#instVars : [
		'sharedLocations',
		'schedules',
		'cutsSpins'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'accessing' }
ILSearch >> coverage [
	"What was tried, in words"

	^ self subclassResponsibility
]

{ #category : 'running' }
ILSearch >> endRun: aRun [
	schedules := schedules + 1.
	aRun scheduler cutsSpins ifTrue: [ cutsSpins := true ].
	aRun log hasGrown ifTrue: [ self shareMore ]
]

{ #category : 'testing' }
ILSearch >> hasNext [
	^ self subclassResponsibility
]

{ #category : 'initialization' }
ILSearch >> initialize [
	super initialize.
	sharedLocations := Set new.
	schedules := 0.
	cutsSpins := false
]

{ #category : 'testing' }
ILSearch >> isComplete [
	"Whether every schedule was tried"

	^ false
]

{ #category : 'running' }
ILSearch >> prepareNext [
	^ self subclassResponsibility
]

{ #category : 'running' }
ILSearch >> prepareRun: aLibrary [
	"Answer whether there is a schedule left to try, and get ready for it"

	self hasNext ifFalse: [ ^ false ].
	aLibrary sharedLocations: sharedLocations.
	self prepareNext.
	^ true
]

{ #category : 'accessing' }
ILSearch >> schedules [
	"How many runs I had"

	^ schedules
]

{ #category : 'running' }
ILSearch >> shareMore [
	"A run found one more place that several processes share"
]
