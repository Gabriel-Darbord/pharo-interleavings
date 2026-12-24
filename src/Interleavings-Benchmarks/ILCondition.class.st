"
I am a condition variable, as `pthread_cond_t` is in C. A process that holds a mutex waits for me with `waitWith:`, which leaves the mutex meanwhile. `signal` wakes one waiting process, and does nothing when there is none. The caller of `signal` need not hold the mutex, which is why I am used here and not a `Monitor`.

Pharo cannot switch processes between two of my reads and writes of `waiting`, so this counter needs no protection.
"
Class {
	#name : 'ILCondition',
	#superclass : 'Object',
	#instVars : [
		'semaphore',
		'waiting'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'initialization' }
ILCondition >> initialize [

	super initialize.
	semaphore := Semaphore new.
	waiting := 0
]

{ #category : 'waiting' }
ILCondition >> signal [
	"Wake one of those who wait"

	waiting > 0 ifTrue: [
			waiting := waiting - 1.
			semaphore signal ]
]

{ #category : 'waiting' }
ILCondition >> waitWith: aMutex [
	"The caller has locked aMutex, and has it again afterwards. As in C, it must look again whether what it waited for is still true"

	waiting := waiting + 1.
	aMutex unlock.
	semaphore wait.
	aMutex lock
]
