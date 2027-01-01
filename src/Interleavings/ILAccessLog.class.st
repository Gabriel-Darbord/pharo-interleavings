"
I see each variable and each element that the processes of a run read or write, and find out which ones they share.

I answer two questions:
- Did the last step do something that another process could notice (`visible`)? If not, giving way before or after it is the same, and the library does not try both.
- Which past did each process have (`ILProcess>>#hash`)? Two runs that reach the same past in every process go on in the same way, so the second one stops there.
"
Class {
	#name : 'ILAccessLog',
	#superclass : 'Object',
	#instVars : [
		'library',
		'records',
		'current',
		'visible',
		'fresh',
		'grown'
	],
	#category : 'Interleavings-Memory',
	#package : 'Interleavings',
	#tag : 'Memory'
}

{ #category : 'recording' }
ILAccessLog >> advance: anILProcess [
	"anILProcess made a step. This matters only if another one was seen to look at where it stands"

	| progress |
	progress := anILProcess progressFor: self.
	progress isShared ifTrue: [ self writeShared: progress ]
]

{ #category : 'recording' }
ILAccessLog >> beVisible [
	"The current process did more than read again what it knew. Tell it now: it may give its turn away before its next step, which then belongs to another process"

	visible := fresh := true.
	current rereads: 0
]

{ #category : 'recording' }
ILAccessLog >> beginStep [

	visible := fresh := false
]

{ #category : 'recording' }
ILAccessLog >> create: anObject [
	"The current process made anObject. Its name comes from there, so that it does not depend on who uses it first, and so does its hash: the virtual machine would take a random one as soon as my dictionary asks for it, and the order of a set would change from run to run. Answer it"

	| key |
	key := current nextKey.
	anObject tryPrimitive: 161 withArgs: { (key \\ 4194303 + 1) }.
	records at: anObject put: key.
	^ anObject
]

{ #category : 'recording' }
ILAccessLog >> current: anILProcess [

	current := anILProcess
]

{ #category : 'recording' }
ILAccessLog >> disturb: anILProcess [
	"The current process changes where anILProcess stands"

	anILProcess == current ifTrue: [ ^ self ].
	self observe: anILProcess.
	anILProcess
		mix: current hash;
		join: current clocks.
	current tick
]

{ #category : 'recording' }
ILAccessLog >> fresh [
	"Whether something happened since the last step other than reading again what was known"

	^ fresh
]

{ #category : 'recording' }
ILAccessLog >> hasGrown [
	"Whether this run found a location that several processes share and that was not known before"

	^ grown
]

{ #category : 'initialization' }
ILAccessLog >> initialize [

	super initialize.
	records := IdentityDictionary new.
	visible := fresh := grown := false
]

{ #category : 'recording' }
ILAccessLog >> library: aLibrary [

	library := aLibrary
]

{ #category : 'recording' }
ILAccessLog >> newLocation: key [

	^ ILLocation new
		  key: key shared: (library sharedLocations includes: key);
		  yourself
]

{ #category : 'recording' }
ILAccessLog >> note: verb of: anObject [
	"For the story of a run: the current process does something to a semaphore or to a process"
]

{ #category : 'recording' }
ILAccessLog >> observe: anILProcess [
	"The current process looks at where anILProcess stands. If nothing says that it must have come this far, it may stand anywhere, and each of its steps then counts"

	| progress |
	anILProcess == current ifTrue: [ ^ self ].
	anILProcess hasStarted ifTrue: [
			progress := anILProcess progressFor: self.
			(progress isShared or: [ anILProcess isReady not and: [ current knows: anILProcess at: anILProcess clock ] ]) ifFalse: [ self share: progress ].
			progress isShared ifTrue: [ self readShared: progress ] ].
	anILProcess isReady ifTrue: [ ^ self ].
	self beVisible.
	current
		mix: anILProcess hash;
		join: anILProcess clocks.
	anILProcess tick
]

{ #category : 'recording' }
ILAccessLog >> read: anObject slot: index [

	(self recordOf: anObject) read: index in: self
]

{ #category : 'recording' }
ILAccessLog >> readLocation: aLocation [

	aLocation isShared ifTrue: [ ^ self readShared: aLocation ].
	(aLocation isWriteKnownBy: current) ifFalse: [
			self share: aLocation.
			^ self readShared: aLocation ].
	(aLocation writer isNil or: [ aLocation writer == current ]) ifFalse: [ current mix: aLocation writeHash ].
	aLocation readBy: current
]

{ #category : 'recording' }
ILAccessLog >> readShared: aLocation [

	visible := true.
	(current isNewRead: aLocation) ifTrue: [ self beVisible ].
	current
		mix: aLocation writeHash;
		join: aLocation writeClocks;
		tick
]

{ #category : 'recording' }
ILAccessLog >> recordOf: anObject [
	| known |
	known := records at: anObject ifAbsent: [ library nameOfOutsider: anObject ].
	known isInteger ifFalse: [ ^ known ].
	^ records at: anObject put: (ILRecord key: known)
]

{ #category : 'recording' }
ILAccessLog >> register: anILProcess [

	records at: anILProcess process put: anILProcess
]

{ #category : 'recording' }
ILAccessLog >> share: aLocation [
	"Two processes use aLocation, with nothing between them to say who is first"

	library sharedLocations add: aLocation key.
	aLocation beShared.
	grown := true
]

{ #category : 'recording' }
ILAccessLog >> visible [
	"Whether something happened since the last step that another process could notice"

	^ visible
]

{ #category : 'recording' }
ILAccessLog >> write: anObject slot: index [

	(self recordOf: anObject) write: index in: self
]

{ #category : 'recording' }
ILAccessLog >> writeLocation: aLocation [

	aLocation isShared ifTrue: [ ^ self writeShared: aLocation ].
	((aLocation isWriteKnownBy: current) and: [ aLocation areReadsKnownBy: current ]) ifFalse: [
			self share: aLocation.
			^ self writeShared: aLocation ].
	(aLocation writer isNil or: [ aLocation writer == current ]) ifFalse: [ current mix: aLocation writeHash ].
	aLocation writtenBy: current
]

{ #category : 'recording' }
ILAccessLog >> writeShared: aLocation [

	self beVisible.
	current
		mix: aLocation writeHash;
		join: aLocation writeClocks.
	aLocation sharedWriteBy: current.
	current tick
]
