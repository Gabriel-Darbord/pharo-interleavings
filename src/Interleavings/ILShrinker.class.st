"
I take switches out of a schedule that fails, as long as what is left fails in the same way. First I take out half of them, then a quarter, and in the end one after the other. When I am done, each switch that is left is needed.
"
Class {
	#name : 'ILShrinker',
	#superclass : 'Object',
	#instVars : [
		'explorer',
		'block',
		'failure',
		'switches',
		'tries',
		'maxTries',
		'deadline'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'initialization' }
ILShrinker >> explorer: anExplorer block: aBlock failure: aFailure switches: anArray [
	explorer := anExplorer.
	block := aBlock.
	failure := aFailure.
	switches := anArray.
	deadline := Time microsecondClockValue + anExplorer timeToShrink asMicroseconds
]

{ #category : 'accessing' }
ILShrinker >> failure [
	"How the shorter schedule fails. The kind is the same, the text may say something else"

	^ failure
]

{ #category : 'initialization' }
ILShrinker >> initialize [
	super initialize.
	tries := 0.
	maxTries := 500
]

{ #category : 'testing' }
ILShrinker >> mayGoOn [
	^ tries < maxTries and: [ Time microsecondClockValue < deadline ]
]

{ #category : 'shrinking' }
ILShrinker >> removeParts: size [
	"Answer whether some part of this size could go"

	| start hasRemoved |
	hasRemoved := false.
	start := 1.
	[ start <= switches size and: [ self mayGoOn ] ] whileTrue: [
		(self try: (switches copyReplaceFrom: start to: (start + size - 1 min: switches size) with: #(  )))
			ifTrue: [ hasRemoved := true ]
			ifFalse: [ start := start + size ] ].
	^ hasRemoved
]

{ #category : 'shrinking' }
ILShrinker >> shrink [
	| size |
	size := switches size + 1 // 2.
	[ size > 0 and: [ self mayGoOn ] ] whileTrue: [
		(self removeParts: size) ifFalse: [ size := size // 2 ] ]
]

{ #category : 'accessing' }
ILShrinker >> switches [
	^ switches
]

{ #category : 'shrinking' }
ILShrinker >> try: fewer [
	"Run with fewer switches. Keep the schedule this makes when it fails in the same way"

	| run |
	tries := tries + 1.
	run := explorer run: block with: (ILLooseReplay switches: fewer).
	(run hasFailed and: [ run failure isLike: failure ]) ifFalse: [ ^ false ].
	run switches size < switches size ifFalse: [ ^ false ].
	switches := run switches.
	failure := run failure.
	^ true
]
