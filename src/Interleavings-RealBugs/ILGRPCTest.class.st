"
I test the lock that grpc-pharo holds while it uses OpenSSL. Nothing here calls C.

The bug: the lock was a `Mutex`. A process that waits for a `Mutex` and is stopped by a deadline gives back a turn that it never had. From then on two processes can be in.
"
Class {
	#name : 'ILGRPCTest',
	#superclass : 'ILRealBugTest',
	#category : 'Interleavings-RealBugs',
	#package : 'Interleavings-RealBugs'
}

{ #category : 'tests' }
ILGRPCTest >> testOneProcessInAtATime [
	"Each process has a deadline around the lock. The one that is in must not see another one come in"

	| class |
	class := self foreignClass: #GRPCOpenSSLLibrary.
	self assertInterleavings: [
			| last |
			((1 to: 3) collect: [ :each |
					 [
						 2 timesRepeat: [
								 [
									 class critical: [
											 last := each.
											 Processor yield.
											 self assert: last equals: each ] ] valueWithin: 5 milliSeconds onTimeout: [ ] ] ] ]) inParallel ]
]
