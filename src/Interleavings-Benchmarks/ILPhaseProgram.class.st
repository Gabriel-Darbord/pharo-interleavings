"
I am `phase01_bad.c`. A thread forgets to unlock a mutex, so the other thread waits for ever, under every schedule. `phase01_ok.c` unlocks it.
"
Class {
	#name : 'ILPhaseProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'x',
		'y'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILPhaseProgram class >> ownBenchmarks [

	^ { (self benchmark: 'phase01_bad' corrected: 'phase01_ok') }
]

{ #category : 'initialization' }
ILPhaseProgram >> initialize [

	super initialize.
	x := ILLock new.
	y := ILLock new
]

{ #category : 'threads' }
ILPhaseProgram >> lockPhases [

	x lock.
	x unlock.
	x lock.
	y lock.
	y unlock.
	y lock.
	y unlock
]

{ #category : 'running' }
ILPhaseProgram >> run [
	"Nobody unlocks x the second time"

	{
		[ self lockPhases ].
		[ self lockPhases ] } inParallel
]

{ #category : 'running' }
ILPhaseProgram >> runCorrected [

	{
		[
			self lockPhases.
			x unlock ].
		[
			self lockPhases.
			x unlock ] } inParallel
]
