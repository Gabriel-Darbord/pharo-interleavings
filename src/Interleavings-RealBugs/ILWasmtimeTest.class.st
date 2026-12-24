"
I test the `WasmWorker` of pharo-wasmtime, which runs all its blocks in one process of its own. Nothing here calls C.

The bug: a client asks whether the process of the worker is terminated, before it starts one. When this process wakes up in the middle of the question, `isTerminated` answers true about a process that lives, and the client starts a second one.
"
Class {
	#name : 'ILWasmtimeTest',
	#superclass : 'ILRealBugTest',
	#category : 'Interleavings-RealBugs',
	#package : 'Interleavings-RealBugs'
}

{ #category : 'accessing' }
ILWasmtimeTest >> interleavingExplorer [
	"The process of the worker waits for ever"

	^ super interleavingExplorer allowProcessesLeftBehind
]

{ #category : 'tests' }
ILWasmtimeTest >> testOneProcessForAllClients [
	"Two clients that do not wait long for their answers. Whatever happens, one process does the work"

	| class |
	class := self foreignClass: #WasmWorker.
	self assertInterleavings: [
			| worker processes |
			worker := class new.
			processes := IdentitySet new.
			worker evaluate: [ processes add: Processor activeProcess ].
			((1 to: 2) collect: [ :each |
					 [
						 [
							 worker evaluate: [
									 processes add: Processor activeProcess.
									 2 milliSeconds wait ] ] valueWithin: 1 milliSecond onTimeout: [ ] ] ]) inParallel.
			worker evaluate: [ processes add: Processor activeProcess ].
			self assert: processes size equals: 1 ]
]
