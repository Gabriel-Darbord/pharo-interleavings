"
I am `indexer_ok.c`. Thirteen threads put four numbers each into a hash table, where each place has a lock.
"
Class {
	#name : 'ILIndexerProgram',
	#superclass : 'ILCorrectProgram',
	#instVars : [
		'table',
		'locks'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILIndexerProgram class >> ownBenchmarks [

	^ { (self benchmark: 'indexer_ok' corrected: 'indexer_ok') }
]

{ #category : 'threads' }
ILIndexerProgram >> index: thread [

	1 to: 4 do: [ :turn |
			| number place |
			number := turn * 11 + thread.
			place := number * 7 \\ table size.
			[ self put: number at: place + 1 ] whileFalse: [ place := place + 1 \\ table size ] ]
]

{ #category : 'initialization' }
ILIndexerProgram >> initialize [

	super initialize.
	table := Array new: 128 withAll: 0.
	locks := (1 to: table size) collect: [ :each | ILLock new ]
]

{ #category : 'table' }
ILIndexerProgram >> put: number at: place [
	"Answer whether the place was free"

	| isFree |
	(locks at: place) lock.
	isFree := (table at: place) = 0.
	isFree ifTrue: [ table at: place put: number ].
	(locks at: place) unlock.
	^ isFree
]

{ #category : 'running' }
ILIndexerProgram >> run [

	((0 to: 12) collect: [ :thread | [ self index: thread ] ]) inParallel
]
