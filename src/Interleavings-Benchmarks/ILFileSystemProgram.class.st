"
I am `fsbench_bad.c`, a model of a file system. Each thread takes an inode and looks for a free block for it. There is one thread more than there are locks of inodes, so the last one uses a lock behind the end of the array. In C this reads the memory of something else, and an assertion says so before. In Pharo the assertion fails as well, under every schedule. `fsbench_ok.c` has one thread fewer.
"
Class {
	#name : 'ILFileSystemProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'blockCount',
		'inodeCount',
		'threadCount',
		'inodeLocks',
		'blockLocks',
		'busy',
		'inodes'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILFileSystemProgram class >> ownBenchmarks [

	^ { (self benchmark: 'fsbench_bad' corrected: 'fsbench_ok') }
]

{ #category : 'threads' }
ILFileSystemProgram >> allocateFor: thread [
	"The numbers begin at 0, as in C"

	| inode |
	inode := thread \\ inodeCount.
	self assert: inode < blockCount.
	(inodeLocks at: inode + 1) lock.
	(inodes at: inode + 1) = 0 ifTrue: [ self findBlockFor: inode ].
	(inodeLocks at: inode + 1) unlock
]

{ #category : 'threads' }
ILFileSystemProgram >> findBlockFor: inode [

	| block |
	block := inode * 2 \\ blockCount.
	blockCount // 2 timesRepeat: [
			(blockLocks at: block + 1) lock.
			(busy at: block + 1) ifFalse: [
					busy at: block + 1 put: true.
					inodes at: inode + 1 put: block + 1.
					^ (blockLocks at: block + 1) unlock ].
			(blockLocks at: block + 1) unlock.
			block := block + 1 \\ blockCount ]
]

{ #category : 'initialization' }
ILFileSystemProgram >> initialize [

	super initialize.
	blockCount := 26.
	inodeCount := 32.
	inodeLocks := (1 to: blockCount) collect: [ :each | ILLock new ].
	blockLocks := (1 to: blockCount) collect: [ :each | ILLock new ].
	busy := Array new: blockCount withAll: false.
	inodes := Array new: inodeCount withAll: 0
]

{ #category : 'running' }
ILFileSystemProgram >> run [

	self runThreads: 27
]

{ #category : 'running' }
ILFileSystemProgram >> runCorrected [

	self runThreads: 26
]

{ #category : 'running' }
ILFileSystemProgram >> runThreads: anInteger [

	threadCount := anInteger.
	((0 to: threadCount - 1) collect: [ :index | [ self allocateFor: index ] ]) inParallel
]
