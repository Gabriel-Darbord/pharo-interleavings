"
I make the switches of a schedule from which some were taken out. A switch says which process stopped after how many steps of its own, and who went on. I make it at the first place where this is possible, and leave it out when it never is.

What comes out is a new schedule, which the trace of the run holds.
"
Class {
	#name : 'ILLooseReplay',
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
ILLooseReplay class >> switches: aCollection [
	^ self new
		  switches: aCollection;
		  yourself
]

{ #category : 'deciding' }
ILLooseReplay >> chooseAmong: count in: aScheduler [
	| next choice |
	index > switches size ifTrue: [ ^ 0 ].
	next := switches at: index.
	(next process = aScheduler active label and: [ aScheduler activeStep >= next step ]) ifFalse: [ ^ 0 ].
	choice := aScheduler candidates findFirst: [ :each |
		          next target = (each
				           ifNil: [ 'time' ]
				           ifNotNil: [ each label ]) ].
	choice = 0 ifFalse: [ index := index + 1 ].
	^ choice
]

{ #category : 'running' }
ILLooseReplay >> start: aScheduler [
	index := 1
]

{ #category : 'accessing' }
ILLooseReplay >> switches: aCollection [
	switches := aCollection
]
