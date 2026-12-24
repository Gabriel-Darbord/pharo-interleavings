"
I run a program once with real processes, and disturb it at random. This is what many people do to find such bugs, and the library is compared with it.

Each method and each block of the programs has a gate where it begins. A process that comes by goes on, or gives its turn to the others, or waits for a millisecond.

`ILNoisyRun class >> gates` answers these gates, for an `ILGateKeeper`.
"
Class {
	#name : 'ILNoisyRun',
	#superclass : 'ILNativeRun',
	#instVars : [
		'random',
		'sleeping'
	],
	#category : 'Interleavings-Benchmarks-Comparison',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Comparison'
}

{ #category : 'gates' }
ILNoisyRun class >> gates [
	"One where each method and each block of the programs begins. A getter has none, because Pharo never switches there"

	| gates |
	gates := OrderedCollection new.
	ILProgram packageTag classes do: [ :class |
		class methods reject: [ :each | each isQuick or: [ each isAbstract ] ] thenDo: [ :each | self gatesOf: each in: gates ] ].
	^ gates
]

{ #category : 'gates' }
ILNoisyRun class >> gatesOf: aCompiledCode in: aCollection [

	aCollection add: (ILGate code: aCompiledCode loop: 0 number: aCollection size + 1).
	aCompiledCode literals do: [ :each |
			(each isKindOf: CompiledBlock) ifTrue: [ self gatesOf: each in: aCollection ].
			(each isKindOf: FullBlockClosure) ifTrue: [ self gatesOf: each compiledBlock in: aCollection ] ]
]

{ #category : 'instance creation' }
ILNoisyRun class >> random: aRandom [

	^ (self plan: Dictionary new gates: 0 duration: 0)
		  random: aRandom;
		  yourself
]

{ #category : 'gates' }
ILNoisyRun >> at: aNumber [
	"Half of the time go on, else let the others go on, for a moment or for longer"

	(self trackOf: thisProcess) ifNil: [ ^ self ].
	(random nextInteger: 4)
		caseOf: {
				([ 1 ] -> [ Processor yield ]).
				([ 2 ] -> [ self sleep ]) }
		otherwise: [ ]
]

{ #category : 'initialization' }
ILNoisyRun >> initialize [

	super initialize.
	sleeping := 0
]

{ #category : 'testing' }
ILNoisyRun >> isOver [

	failure ifNotNil: [ ^ true ].
	^ sleeping = 0 and: [ super isOver ]
]

{ #category : 'initialization' }
ILNoisyRun >> random: aRandom [

	random := aRandom
]

{ #category : 'gates' }
ILNoisyRun >> sleep [
	"I count the sleepers, because they do not wait for another process of the program"

	sleeping := sleeping + 1.
	(Delay forMilliseconds: 1) wait.
	sleeping := sleeping - 1
]
