"
I am a mutex, as `pthread_mutex_t` is in C: `lock` waits until nobody has locked me, also when the caller did so itself, and `unlock` lets the next one in.

I am a class of my own because `lock` and `unlock` are function calls in C. The primitives `Semaphore>>wait` and `signal` are not enough: between `a wait. b wait`, Pharo never switches processes when both semaphores are free, so two processes that do this in opposite order cannot block each other. Between `a lock. b lock` it can, as with `Mutex>>critical:`.
"
Class {
	#name : 'ILLock',
	#superclass : 'Object',
	#instVars : [
		'semaphore'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'initialization' }
ILLock >> initialize [

	super initialize.
	semaphore := Semaphore forMutualExclusion
]

{ #category : 'locking' }
ILLock >> lock [

	semaphore wait
]

{ #category : 'locking' }
ILLock >> unlock [

	semaphore signal
]
