"
I am `bluetooth_driver_bad.c`, a model of a Windows driver. One thread stops the driver while main adds work to it. Main looks at `stoppingFlag` before it counts its work in `pendingIo`; when the driver stops in between, main works with a stopped driver.

SCTBench has no correct version. Ours counts the work first and looks at the flag afterwards.
"
Class {
	#name : 'ILBluetoothProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'pendingIo',
		'stoppingFlag',
		'stoppingEvent',
		'stopped',
		'atomic'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILBluetoothProgram class >> ownBenchmarks [

	^ { (self benchmark: 'bluetooth_driver_bad' corrected: 'ours') }
]

{ #category : 'threads' }
ILBluetoothProgram >> add: aBlock [
	"aBlock answers whether the driver takes work"

	aBlock value ifTrue: [ self assert: self stopped not ].
	self endWork
]

{ #category : 'work' }
ILBluetoothProgram >> beginWork [
	"The driver can stop between the first line and the second"

	self stoppingFlag ifTrue: [ ^ false ].
	self countWork: 1.
	^ true
]

{ #category : 'work' }
ILBluetoothProgram >> beginWorkSafely [

	self countWork: 1.
	^ self stoppingFlag not
]

{ #category : 'work' }
ILBluetoothProgram >> countWork: anInteger [
	"In one atomic step"

	| count |
	atomic lock.
	count := self pendingIo + anInteger.
	self pendingIo: count.
	atomic unlock.
	^ count
]

{ #category : 'work' }
ILBluetoothProgram >> endWork [

	(self countWork: -1) = 0 ifTrue: [ self stoppingEvent: true ]
]

{ #category : 'initialization' }
ILBluetoothProgram >> initialize [

	super initialize.
	pendingIo := 1.
	stoppingFlag := stoppingEvent := stopped := false.
	atomic := ILLock new
]

{ #category : 'accessing' }
ILBluetoothProgram >> pendingIo [

	^ pendingIo
]

{ #category : 'accessing' }
ILBluetoothProgram >> pendingIo: anInteger [

	pendingIo := anInteger
]

{ #category : 'running' }
ILBluetoothProgram >> run [

	self runAdding: [ self beginWork ]
]

{ #category : 'running' }
ILBluetoothProgram >> runAdding: aBlock [
	"Main is one of the two threads, and waits for the other"

	| done |
	done := Semaphore new.
	[
		self stop.
		done signal ] fork.
	self add: aBlock.
	done wait
]

{ #category : 'running' }
ILBluetoothProgram >> runCorrected [

	self runAdding: [ self beginWorkSafely ]
]

{ #category : 'threads' }
ILBluetoothProgram >> stop [

	self stoppingFlag: true.
	self endWork.
	self stoppingEvent ifTrue: [ self stopped: true ]
]

{ #category : 'accessing' }
ILBluetoothProgram >> stopped [

	^ stopped
]

{ #category : 'accessing' }
ILBluetoothProgram >> stopped: aBoolean [

	stopped := aBoolean
]

{ #category : 'accessing' }
ILBluetoothProgram >> stoppingEvent [

	^ stoppingEvent
]

{ #category : 'accessing' }
ILBluetoothProgram >> stoppingEvent: aBoolean [

	stoppingEvent := aBoolean
]

{ #category : 'accessing' }
ILBluetoothProgram >> stoppingFlag [

	^ stoppingFlag
]

{ #category : 'accessing' }
ILBluetoothProgram >> stoppingFlag: aBoolean [

	stoppingFlag := aBoolean
]
