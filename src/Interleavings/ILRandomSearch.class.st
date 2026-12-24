"
I choose schedules at random, in two ways that take turns.

The first is that of ""A Randomized Scheduler with Probabilistic Guarantees of Finding Bugs"" (Burckhardt, Kothari, Musuvathi and Nagarakatte, 2010). Each process of a run gets a random rank, and so does the clock. The one with the highest rank that can go on does. At a few random choices of the run, the process that runs gets the lowest rank. A bug that needs few switches is then found with a probability that can be computed, also in a long test, where a coin thrown at each choice would hardly ever let one process wait for long.

The second is this coin: at each choice, all processes that can go on have the same chance. All of them then come forward at the same pace, which finds bugs that need many processes to be under way at the same time.

My random numbers come from an `ILRandom`, so the same seed gives the same schedules in each version of Pharo.
"
Class {
	#name : 'ILRandomSearch',
	#superclass : 'ILSearch',
	#instVars : [
		'seed',
		'random',
		'changes',
		'choices',
		'longest',
		'depth',
		'lowest',
		'ranks',
		'timeRank',
		'isWalk'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'deciding' }
ILRandomSearch >> chooseAmong: count in: aScheduler [

	choices := choices + 1.
	^ isWalk
		  ifTrue: [ (random atMost: count + 1) - 1 ]
		  ifFalse: [ self chooseByRankIn: aScheduler ]
]

{ #category : 'deciding' }
ILRandomSearch >> chooseByRankIn: aScheduler [

	| best choice |
	(changes includes: choices) ifTrue: [ self lower: aScheduler active ].
	best := self rankOf: aScheduler active.
	choice := 0.
	aScheduler candidates withIndexDo: [ :each :index |
			| rank |
			rank := each ifNil: [ timeRank ] ifNotNil: [ self rankOf: each ].
			rank > best ifTrue: [
					best := rank.
					choice := index.
					each ifNil: [ timeRank := random next ] ] ].
	^ choice
]

{ #category : 'accessing' }
ILRandomSearch >> coverage [
	^ '{1} random schedules with seed {2}' format: {
		  schedules.
		  seed }
]

{ #category : 'accessing' }
ILRandomSearch >> depth: anInteger [
	"At how many choices of a run, at most, the process that runs gets the lowest rank"

	depth := anInteger
]

{ #category : 'running' }
ILRandomSearch >> endRun: aRun [
	super endRun: aRun.
	longest := longest max: choices
]

{ #category : 'running' }
ILRandomSearch >> gaveWay: anILProcess [
	"Else it would get the turn back at once, and wait for ever for what the others do"

	self lower: anILProcess
]

{ #category : 'testing' }
ILRandomSearch >> hasNext [
	^ true
]

{ #category : 'initialization' }
ILRandomSearch >> initialize [

	super initialize.
	self seed: 1.
	depth := 5.
	longest := 20.
	isWalk := true
]

{ #category : 'private' }
ILRandomSearch >> lower: anILProcess [
	lowest := lowest - 1.
	ranks at: anILProcess put: lowest
]

{ #category : 'running' }
ILRandomSearch >> prepareNext [

	isWalk := isWalk not.
	ranks := IdentityDictionary new.
	timeRank := random next.
	lowest := choices := 0.
	changes := (1 to: (random atMost: depth + 1) - 1) collect: [ :each | random atMost: longest ]
]

{ #category : 'private' }
ILRandomSearch >> rankOf: anILProcess [
	^ ranks at: anILProcess ifAbsentPut: [ random next ]
]

{ #category : 'accessing' }
ILRandomSearch >> seed: anInteger [
	seed := anInteger.
	random := ILRandom seed: anInteger
]
