"
I say that a schedule does not fit the test it is played on: the code has changed, or the test does not do the same thing each time.

A test does not do the same thing each time when it uses something the library does not control, such as random numbers from a generator made before the test.
"
Class {
	#name : 'InterleavingMismatch',
	#superclass : 'Error',
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}
