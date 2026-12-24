"
I am a queue of tasks. One thread, my owner, pushes and pops tasks at my tail. All others may steal them at my head. Only `steal` needs a lock always; the owner needs it when I am full, or when a thief may be after the same task. This is the THE protocol of Cilk (M. Frigo, C. E. Leiserson and K. H. Randall, The Implementation of the Cilk-5 Multithreaded Language, 1998), with the operations in the order they have in SCTBench.

My elements are an array whose size is a power of 2, and `mask` is this size minus 1. A thief moves `head` before it takes the task, so `push:` must always leave one place free: it may push when tail < head + mask. With the bug, `room` is mask + 1, and a task can be written over the one that a thief is about to take.

```smalltalk
(ILWorkStealingQueue size: 2) push: 3; pop
```
"
Class {
	#name : 'ILWorkStealingQueue',
	#superclass : 'Object',
	#instVars : [
		'head',
		'tail',
		'elements',
		'mask',
		'mutex',
		'room'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'instance creation' }
ILWorkStealingQueue class >> size: anInteger [

	^ self new
		  size: anInteger;
		  yourself
]

{ #category : 'locking' }
ILWorkStealingQueue >> acquire [

	mutex lock
]

{ #category : 'accessing' }
ILWorkStealingQueue >> elements [

	^ elements
]

{ #category : 'accessing' }
ILWorkStealingQueue >> elements: anArray [

	elements := anArray
]

{ #category : 'initialization' }
ILWorkStealingQueue >> forgetFreePlace [
	"This is the bug"

	room := 1
]

{ #category : 'operations' }
ILWorkStealingQueue >> growFrom: start count: count [

	| newElements |
	newElements := Array new: self mask + 1 * 2.
	0 to: count - 1 do: [ :index | newElements at: index + 1 put: (self elements at: (start + index bitAnd: self mask) + 1) ].
	self elements: newElements.
	self mask: newElements size - 1.
	self head: 0.
	self tail: count
]

{ #category : 'accessing' }
ILWorkStealingQueue >> head [

	^ head
]

{ #category : 'accessing' }
ILWorkStealingQueue >> head: anInteger [

	head := anInteger
]

{ #category : 'initialization' }
ILWorkStealingQueue >> initialize [

	super initialize.
	head := tail := room := 0.
	mutex := ILLock new
]

{ #category : 'initialization' }
ILWorkStealingQueue >> makeRoom [
	"For the notes that some of my subclasses take"

	
]

{ #category : 'accessing' }
ILWorkStealingQueue >> mask [

	^ mask
]

{ #category : 'accessing' }
ILWorkStealingQueue >> mask: anInteger [

	mask := anInteger
]

{ #category : 'operations' }
ILWorkStealingQueue >> pop [
	"Answer a task from the tail, or nil"

	| position |
	position := self tail - 1.
	self tail: position.
	self head <= position ifTrue: [ ^ self elements at: (position bitAnd: self mask) + 1 ].
	self tail: position + 1.
	^ self popAlone
]

{ #category : 'operations' }
ILWorkStealingQueue >> popAlone [
	"No thief can come between"

	| position task |
	self acquire.
	position := self tail - 1.
	self tail: position.
	self head <= position
		ifTrue: [ task := self elements at: (position bitAnd: self mask) + 1 ]
		ifFalse: [ self tail: position + 1 ].
	self head > position ifTrue: [
			self head: 0.
			self tail: 0.
			task := nil ].
	self release.
	^ task
]

{ #category : 'operations' }
ILWorkStealingQueue >> push: aTask [

	| position |
	position := self tail.
	position < (self head + self mask + room) ifFalse: [ ^ self pushAlone: aTask ].
	self elements at: (position bitAnd: self mask) + 1 put: aTask.
	self tail: position + 1
]

{ #category : 'operations' }
ILWorkStealingQueue >> pushAlone: aTask [
	"No thief can come between. Grow when there is no free place"

	| start count position |
	self acquire.
	start := self head.
	count := self tail - start.
	start := start bitAnd: self mask.
	self head: start.
	self tail: start + count.
	count >= self mask ifTrue: [ self growFrom: start count: count ].
	self assert: count < self mask.
	position := self tail.
	self elements at: (position bitAnd: self mask) + 1 put: aTask.
	self tail: position + 1.
	self release
]

{ #category : 'locking' }
ILWorkStealingQueue >> release [

	mutex unlock
]

{ #category : 'initialization' }
ILWorkStealingQueue >> size: anInteger [
	"A power of 2"

	elements := Array new: anInteger.
	mask := anInteger - 1
]

{ #category : 'operations' }
ILWorkStealingQueue >> steal [
	"Answer a task from the head, or nil. For all threads but the owner"

	| position task |
	self acquire.
	position := self head.
	self head: position + 1.
	position < self tail
		ifTrue: [ task := self elements at: (position bitAnd: self mask) + 1 ]
		ifFalse: [ self head: position ].
	self release.
	^ task
]

{ #category : 'accessing' }
ILWorkStealingQueue >> tail [

	^ tail
]

{ #category : 'accessing' }
ILWorkStealingQueue >> tail: anInteger [

	tail := anInteger
]

{ #category : 'initialization' }
ILWorkStealingQueue >> threads: aCollection [
	"The threads that will use me, for those of my subclasses that want to know"

	
]
