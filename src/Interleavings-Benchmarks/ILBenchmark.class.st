"
I am one program of SCTBench under the name it has there, with the numbers of threads and turns it has there.

- `test` is a block for an `InterleavingExplorer`. Each time it makes a new program and runs it with its bug.
- `correctedTest` is the same without the bug.
- `correction` says where the version without the bug comes from: its name in SCTBench, or 'ours'.

`ILProgram benchmarks` answers all of us.
"
Class {
	#name : 'ILBenchmark',
	#superclass : 'Object',
	#instVars : [
		'name',
		'maker',
		'correction'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'instance creation' }
ILBenchmark class >> name: aString maker: aBlock correction: anotherString [
	"aBlock makes a new program"

	^ self new
		  name: aString maker: aBlock correction: anotherString;
		  yourself
]

{ #category : 'accessing' }
ILBenchmark >> correctedTest [

	^ [
		  maker value runCorrected.
		  true ]
]

{ #category : 'accessing' }
ILBenchmark >> correction [
	"Where the version without the bug comes from: its name in SCTBench, or 'ours'"

	^ correction
]

{ #category : 'testing' }
ILBenchmark >> hasBug [
	"Some programs of SCTBench have only a correct version"

	^ maker value hasBug
]

{ #category : 'accessing' }
ILBenchmark >> name [

	^ name
]

{ #category : 'initialization' }
ILBenchmark >> name: aString maker: aBlock correction: anotherString [

	name := aString.
	maker := aBlock.
	correction := anotherString
]

{ #category : 'accessing' }
ILBenchmark >> newProgram [

	^ maker value
]

{ #category : 'printing' }
ILBenchmark >> printOn: aStream [

	aStream
		<< 'ILProgram benchmarkNamed: ';
		print: name
]

{ #category : 'accessing' }
ILBenchmark >> test [

	^ [
		  maker value run.
		  true ]
]
