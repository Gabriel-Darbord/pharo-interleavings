"
I am a test of another library, where a bug was found and corrected. My subclasses say what must always hold, and nothing of the bug. They fail with the version before the correction, and pass with the one after it.

The other libraries are not loaded with this one, so I look for their classes by name, and skip my tests when they are not there. `docs/real-bugs.md` says how to load each version.
"
Class {
	#name : 'ILRealBugTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-RealBugs',
	#package : 'Interleavings-RealBugs'
}

{ #category : 'testing' }
ILRealBugTest class >> isAbstract [

	^ self == ILRealBugTest
]

{ #category : 'accessing' }
ILRealBugTest >> foreignClass: aSymbol [
	"Skip the test when the library of this class is not loaded"

	^ self class environment at: aSymbol ifAbsent: [ self skip: 'There is no class ' , aSymbol ]
]

{ #category : 'accessing' }
ILRealBugTest >> interleavingExplorer [

	^ super interleavingExplorer timeLimit: 20 seconds
]
