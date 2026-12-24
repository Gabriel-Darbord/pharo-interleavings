"
I make the switches of a known schedule again, each at the same place. When the run does not go through these places, the code is not the one the schedule was found with, and I signal an `InterleavingMismatch`.
"
Class {
	#name : 'ILReplay',
	#superclass : 'ILStrategy',
	#instVars : [
		'switches',
		'index',
		'scheduler'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'instance creation' }
ILReplay class >> switches: aCollection [
	"aCollection holds instances of ILSwitch"

	^ self new
		  switches: aCollection;
		  yourself
]

{ #category : 'deciding' }
ILReplay >> chooseAmong: count in: aScheduler [
	| next choice |
	(self insistsAt: aScheduler point) ifFalse: [ ^ 0 ].
	next := switches at: index.
	index := index + 1.
	(next isAt: aScheduler code) ifFalse: [
		self mismatch: ('{1} is in {2} at its step {3}, and the schedule says {4}' format: {
				 aScheduler active name.
				 aScheduler place.
				 next step.
				 next place }) ].
	choice := next choiceIn: aScheduler.
	choice = 0 ifTrue: [ self mismatch: ('{1} cannot go on when the schedule gives it the turn, in {2}' format: { next target. next place }) ].
	^ choice
]

{ #category : 'deciding' }
ILReplay >> finish: aScheduler [
	index <= switches size ifTrue: [ self mismatch: 'the run was over before all switches were made' ]
]

{ #category : 'deciding' }
ILReplay >> insistsAt: aPoint [
	^ index <= switches size and: [ (switches at: index) isDueIn: scheduler ]
]

{ #category : 'deciding' }
ILReplay >> mismatch: aString [
	InterleavingMismatch signal: 'The schedule does not fit the test: ' , aString
]

{ #category : 'running' }
ILReplay >> start: aScheduler [
	scheduler := aScheduler.
	index := 1
]

{ #category : 'deciding' }
ILReplay >> switches: aCollection [
	switches := aCollection asArray.
	index := 1
]
