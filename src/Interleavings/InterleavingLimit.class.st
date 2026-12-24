"
I say that a test does something the library cannot control, such as a call to C, a socket, a file or a real clock.

My message names the place. A test that raises me was not checked: this is never the same as ""no bug found"".
"
Class {
	#name : 'InterleavingLimit',
	#superclass : 'Error',
	#instVars : [
		'place'
	],
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'accessing' }
InterleavingLimit >> place [
	"The method that did it, or nil when it is only in my message"

	^ place
]

{ #category : 'accessing' }
InterleavingLimit >> place: aString [

	place := aString
]
