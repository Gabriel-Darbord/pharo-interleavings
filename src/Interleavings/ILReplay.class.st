"
I make the switches of a known schedule again, each at the same place. When the run does not go through these places, the code is not the one the schedule was found with, and I signal an `InterleavingMismatch`.
"
Class {
	#name : 'ILReplay',
	#superclass : 'ILStrategy',
	#instVars : [
		'switches',
		'index'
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
	| next |
	(self insistsAt: aScheduler point) ifFalse: [ ^ 0 ].
	next := switches at: index.
	index := index + 1.
	(next isAt: aScheduler code) ifFalse: [
		self mismatch: ('at step {1} the run is in {2}, and the schedule says {3}' format: { next point. aScheduler place. next place }) ].
	next choice > count ifTrue: [ self mismatch: 'there is nobody to give the turn to in ' , next place ].
	^ next choice
]

{ #category : 'deciding' }
ILReplay >> finish: aScheduler [
	index <= switches size ifTrue: [ self mismatch: 'the run was over before all switches were made' ]
]

{ #category : 'deciding' }
ILReplay >> insistsAt: aPoint [
	^ index <= switches size and: [ (switches at: index) point = aPoint ]
]

{ #category : 'deciding' }
ILReplay >> mismatch: aString [
	InterleavingMismatch signal: 'The schedule does not fit the test: ' , aString
]

{ #category : 'deciding' }
ILReplay >> start: aScheduler [
	index := 1
]

{ #category : 'deciding' }
ILReplay >> switches: aCollection [
	switches := aCollection asArray.
	index := 1
]
