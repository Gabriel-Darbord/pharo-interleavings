"
I put gates into methods and take them out again. The methods are copies: I put them into the method dictionaries of their classes, in the place of those of the image, and put the old ones back when I am done. No change is announced, so no tool notices.

Blocks that exist already, such as the test itself, get the copy of their code.
"
Class {
	#name : 'ILGateKeeper',
	#superclass : 'Object',
	#instVars : [
		'gates',
		'block',
		'insertions',
		'originals',
		'closures'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'instance creation' }
ILGateKeeper class >> gates: aCollection block: aBlock [
	^ self new
		  gates: aCollection block: aBlock;
		  yourself
]

{ #category : 'installing' }
ILGateKeeper >> blocksOf: aCompiledCode [
	"A block that uses nothing around it is made by the compiler, and is a literal itself"

	| blocks |
	blocks := OrderedCollection new.
	aCompiledCode literals do: [ :each |
		(each isKindOf: CompiledBlock) ifTrue: [ blocks add: each ].
		(each isKindOf: BlockClosure) ifTrue: [ blocks add: each compiledBlock ] ].
	^ blocks
]

{ #category : 'preparing' }
ILGateKeeper >> copyOf: aMethod with: places [
	"The last places come first, because each text moves what is behind it"

	| source |
	source := aMethod sourceCode.
	(places sorted: [ :a :b | a key >= b key ]) do: [ :each |
		source := String streamContents: [ :stream |
			          stream
				          << (source first: each key - 1);
				          << each value;
				          << (source allButFirst: each key - 1) ] ].
	^ [
	  aMethod methodClass compiler
		  source: source;
		  compile ] on: Error , Notification do: [ :error |
		  InterleavingLimit signal: ('{1} cannot be compiled with a gate in it: {2}' format: {
				   aMethod printString.
				   error description }) ]
]

{ #category : 'running' }
ILGateKeeper >> during: aBlock [
	"Whatever happens in aBlock, the methods of the image are put back"

	| copies |
	self insertGates.
	self insertTraps.
	self findClosuresIn: block.
	copies := OrderedCollection new.
	insertions keysAndValuesDo: [ :method :places | copies add: method -> (self copyOf: method with: places) ].
	^ [
	  copies do: [ :each | self put: each value inPlaceOf: each key ].
	  self watchNewProcesses.
	  aBlock value ] ensure: [ self putBack ]
]

{ #category : 'preparing' }
ILGateKeeper >> findClosuresIn: anObject [
	"The test may hold other blocks, in its variables or in the arrays with the variables it shares with others"

	((anObject isKindOf: BlockClosure) or: [ anObject class == Array ]) ifFalse: [ ^ self ].
	(closures includes: anObject) ifTrue: [ ^ self ].
	anObject class == Array ifFalse: [ closures add: anObject ].
	1 to: anObject basicSize do: [ :index | self findClosuresIn: (anObject basicAt: index) ]
]

{ #category : 'initialization' }
ILGateKeeper >> gates: aCollection block: aBlock [
	gates := aCollection.
	block := aBlock
]

{ #category : 'initialization' }
ILGateKeeper >> initialize [
	super initialize.
	insertions := IdentityDictionary new.
	originals := OrderedCollection new.
	closures := IdentitySet new
]

{ #category : 'preparing' }
ILGateKeeper >> insert: anAssociation in: aMethod [
	(insertions at: aMethod ifAbsentPut: [ OrderedCollection new ]) add: anAssociation
]

{ #category : 'preparing' }
ILGateKeeper >> insertGates [
	gates do: [ :each | self insert: each insertion in: each code method ]
]

{ #category : 'preparing' }
ILGateKeeper >> insertTraps [
	{
		UnhandledException.
		UnhandledError.
		SystemNotification } do: [ :each |
		each compiledMethodAt: #defaultAction ifPresent: [ :method |
			| start |
			start := method sourceNode body statements first start.
			self insert: start -> '(ILNativeRun trap: self) ifTrue: [ ^ nil ]. ' in: method ] ifAbsent: [  ] ]
]

{ #category : 'installing' }
ILGateKeeper >> put: aCopy inPlaceOf: aMethod [
	| dictionary |
	dictionary := aMethod methodClass methodDict.
	(dictionary at: aMethod selector ifAbsent: [ nil ]) == aMethod ifTrue: [
		originals add: [ dictionary at: aMethod selector put: aMethod ].
		dictionary at: aMethod selector put: aCopy ].
	self putBlocksOf: aCopy inPlaceOf: aMethod
]

{ #category : 'installing' }
ILGateKeeper >> putBack [
	originals reverseDo: [ :each | each value ].
	originals removeAll
]

{ #category : 'installing' }
ILGateKeeper >> putBlocksOf: aCopy inPlaceOf: aCompiledCode [
	"Both have the same blocks, in the same order"

	(self blocksOf: aCompiledCode) with: (self blocksOf: aCopy) do: [ :old :new |
		closures do: [ :each |
			each compiledBlock == old ifTrue: [
				originals add: [ each compiledBlock: old ].
				each compiledBlock: new ] ].
		self putBlocksOf: new inPlaceOf: old ]
]

{ #category : 'installing' }
ILGateKeeper >> watchNewProcesses [
	"The processes of the test get the same names as in the simulation"

	| dictionary |
	dictionary := Process class methodDict.
	originals add: [ dictionary removeKey: #basicNew ifAbsent: [  ] ].
	dictionary at: #basicNew put: (Process class compiler
			 source: 'basicNew
	^ ILNativeRun adopt: super basicNew';
			 compile)
]
