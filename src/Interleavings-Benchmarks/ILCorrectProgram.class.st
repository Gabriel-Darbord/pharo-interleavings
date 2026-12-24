"
I am a program that SCTBench has only without a bug. Both `run` and `runCorrected` run it.
"
Class {
	#name : 'ILCorrectProgram',
	#superclass : 'ILProgram',
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'testing' }
ILCorrectProgram >> hasBug [

	^ false
]

{ #category : 'running' }
ILCorrectProgram >> runCorrected [

	self run
]
