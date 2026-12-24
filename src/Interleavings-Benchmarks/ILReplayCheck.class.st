"
I check that a schedule still makes the same failure in another image.

One image finds the failures and writes them to a file, one line for each program: its name, what the failure said, and the schedule. For each program, there is the schedule that was found first and the shortest one.

```smalltalk
'failures.ston' asFileReference writeStreamDo: [ :out | ILReplayCheck writeFailuresOn: out ]
```

A new image replays each of them 100 times, and writes how many times the same failure came:

```smalltalk
'failures.ston' asFileReference readStreamDo: [ :in |
	String streamContents: [ :out | ILReplayCheck replay: in times: 100 on: out ] ]
```

"
Class {
	#name : 'ILReplayCheck',
	#superclass : 'Object',
	#category : 'Interleavings-Benchmarks-Comparison',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Comparison'
}

{ #category : 'replaying' }
ILReplayCheck class >> failureOf: anILBenchmark with: aSchedule [
	"What the program says at the end of this schedule"

	^ (InterleavingExplorer new replay: aSchedule of: anILBenchmark test) failure printString
]

{ #category : 'replaying' }
ILReplayCheck class >> replay: aReadStream times: count on: aWriteStream [
	"One line for each schedule. Answer whether each one made the same failure each time"

	| isSame |
	isSame := true.
	[ aReadStream atEnd ] whileFalse: [
			| line benchmark schedule same |
			line := STON fromString: aReadStream nextLine.
			benchmark := ILProgram benchmarkNamed: line first.
			schedule := InterleavingSchedule fromArray: line third.
			same := (1 to: count) count: [ :each | (self failureOf: benchmark with: schedule) = line second ].
			isSame := isSame and: [ same = count ].
			aWriteStream
				<< ('{1}: the same failure {3} times of {4}, switches: {2}' format: {
								 line first.
								 schedule size.
								 same.
								 count });
				lf ].
	^ isSame
]

{ #category : 'writing' }
ILReplayCheck class >> write: aSchedule of: anILBenchmark on: aStream [

	aStream
		<< (STON toString: {
						 anILBenchmark name.
						 (self failureOf: anILBenchmark with: aSchedule).
						 aSchedule asArray });
		lf
]

{ #category : 'writing' }
ILReplayCheck class >> writeFailuresOn: aStream [

	ILProgram benchmarks select: [ :each | each hasBug ] thenDo: [ :each |
			| report |
			report := InterleavingExplorer new
				          timeLimit: 5 minutes;
				          check: each test.
			self write: report found of: each on: aStream.
			self write: report schedule of: each on: aStream ]
]
