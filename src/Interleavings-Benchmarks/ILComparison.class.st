"
I compare how the bug of one program is found: by the library, by real processes that wait at random places, and by real processes that only run the program again and again. The last two get the time the library took, and at least one second.

All the programs, as the tables of `benchmarks/results.md`:

```smalltalk
ILComparison writeAllOn: aStream
```

One of them:

```smalltalk
(ILComparison of: (ILProgram benchmarkNamed: 'account_bad')) writeOn: aStream
```
"
Class {
	#name : 'ILComparison',
	#superclass : 'Object',
	#instVars : [
		'benchmark',
		'report',
		'seconds'
	],
	#category : 'Interleavings-Benchmarks-Comparison',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Comparison'
}

{ #category : 'instance creation' }
ILComparison class >> of: anILBenchmark [

	^ self new
		  benchmark: anILBenchmark;
		  yourself
]

{ #category : 'reporting' }
ILComparison class >> writeAllOn: aStream [

	self writeBugsOn: aStream.
	aStream lf.
	self writeCorrectedOn: aStream
]

{ #category : 'reporting' }
ILComparison class >> writeBugsOn: aStream [

	aStream
		<<
			'| Program | Failure | Schedules | Time (ms) | Switches | Confirmed at try | Same time (s) | Random waiting | Plain repetition | Random schedules only | Their switches, before and after shortening |';
		lf;
		<< '| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |';
		lf.
	ILProgram benchmarks select: [ :each | each hasBug ] thenDo: [ :each | (self of: each) writeOn: aStream ]
]

{ #category : 'reporting' }
ILComparison class >> writeCorrectedOn: aStream [

	aStream
		<< '| Program | Corrected version | Failure | Covered | Schedules | Time (ms) |';
		lf;
		<< '| --- | --- | --- | --- | ---: | ---: |';
		lf.
	ILProgram benchmarks do: [ :each | (self of: each) writeCorrectedOn: aStream ]
]

{ #category : 'initialization' }
ILComparison >> benchmark: anILBenchmark [

	benchmark := anILBenchmark
]

{ #category : 'running' }
ILComparison >> explorer [
	"The settings are those anybody gets, but for the time: a program with a hundred threads needs more"

	^ InterleavingExplorer new
		  timeLimit: 5 minutes;
		  yourself
]

{ #category : 'running' }
ILComparison >> tryAtRandom [
	"The library again, without its first part"

	| atRandom |
	atRandom := self explorer
		            maxSchedules: 0;
		            check: benchmark test.
	atRandom hasFailed ifFalse: [
			^ {
				  ('not found in {1}' format: { atRandom schedules }).
				  '' } ].
	^ {
		  atRandom schedules.
		  ('{1} to {2}' format: {
				   atRandom found size.
				   atRandom schedule size }) }
]

{ #category : 'running' }
ILComparison >> tryPlainly [

	^ self tryWith: [ ILNativeRun plan: Dictionary new gates: 0 duration: 0 ] gates: #(  )
]

{ #category : 'running' }
ILComparison >> tryWith: aBlock gates: aCollection [
	"Run the program with real processes until it fails, as long as there is time. aBlock makes the native run"

	| runs failure end |
	runs := 0.
	end := Time microsecondClockValue + (seconds * 1000000).
	(ILGateKeeper gates: aCollection block: benchmark test) during: [
			[ failure isNil and: [ Time microsecondClockValue < end ] ] whileTrue: [
					runs := runs + 1.
					failure := aBlock value run: benchmark test ] ].
	^ (failure ifNil: [ 'not found in {1}' ] ifNotNil: [ 'found at {1}' ]) format: { runs }
]

{ #category : 'running' }
ILComparison >> tryWithNoise [

	| random |
	random := Random seed: 1.
	^ self tryWith: [ ILNoisyRun random: random ] gates: ILNoisyRun gates
]

{ #category : 'reporting' }
ILComparison >> writeCorrectedOn: aStream [

	report := self explorer
		          timeLimit: 10 seconds;
		          check: benchmark correctedTest.
	self
		writeRow: {
				benchmark name.
				benchmark correction.
				(report hasFailed
					 ifTrue: [ report failure kind ]
					 ifFalse: [ 'none' ]).
				report coverage.
				report schedules.
				report duration asMilliSeconds }
		on: aStream
]

{ #category : 'reporting' }
ILComparison >> writeOn: aStream [

	| confirmation |
	report := self explorer check: benchmark test.
	seconds := report duration asMilliSeconds / 1000 max: 1.
	confirmation := report confirm.
	self
		writeRow: {
				benchmark name.
				report failure kind.
				report schedules.
				report duration asMilliSeconds.
				report schedule size.
				(confirmation isConfirmed
					 ifTrue: [ confirmation tries ]
					 ifFalse: [ 'no' ]).
				(seconds printShowingDecimalPlaces: 1).
				self tryWithNoise.
				self tryPlainly } , self tryAtRandom
		on: aStream
]

{ #category : 'reporting' }
ILComparison >> writeRow: anArray on: aStream [

	aStream << '|'.
	anArray do: [ :each | aStream << ' ' << each asString << ' |' ].
	aStream
		lf;
		flush
]
