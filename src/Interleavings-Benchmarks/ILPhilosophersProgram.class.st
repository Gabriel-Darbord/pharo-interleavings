"
I am `din_phil2_sat.c` to `din_phil7_sat.c`, the dining philosophers. Each philosopher takes two forks and puts them back, all in one atomic step, then counts itself. The last one to do so fails, which happens nearly always. `din_phil2_unsat.c` and the others do not count.
"
Class {
	#name : 'ILPhilosophersProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'n',
		'forks',
		'phil',
		'atomic'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILPhilosophersProgram class >> ownBenchmarks [

	^ (2 to: 7) collect: [ :each |
		  self benchmark: ('din_phil{1}_sat' format: { each }) corrected: ('din_phil{1}_unsat' format: { each }) new: [ self new count: each ] ]
]

{ #category : 'threads' }
ILPhilosophersProgram >> count [

	self phil: self phil + 1.
	self phil = n ifTrue: [ self assert: false ]
]

{ #category : 'initialization' }
ILPhilosophersProgram >> count: anInteger [

	n := anInteger.
	forks := (1 to: n) collect: [ :each | ILLock new ].
	phil := 0.
	atomic := ILLock new
]

{ #category : 'threads' }
ILPhilosophersProgram >> eat: index [

	| left right |
	left := forks at: index.
	right := forks at: index \\ n + 1.
	atomic lock.
	right lock.
	left lock.
	left unlock.
	right unlock.
	atomic unlock
]

{ #category : 'accessing' }
ILPhilosophersProgram >> phil [

	^ phil
]

{ #category : 'accessing' }
ILPhilosophersProgram >> phil: anInteger [

	phil := anInteger
]

{ #category : 'running' }
ILPhilosophersProgram >> run [

	self runEach: [ :index |
			self eat: index.
			self count ]
]

{ #category : 'running' }
ILPhilosophersProgram >> runCorrected [

	self runEach: [ :index | self eat: index ]
]

{ #category : 'running' }
ILPhilosophersProgram >> runEach: aBlock [

	((1 to: n) collect: [ :index | [ aBlock value: index ] ]) inParallel
]
