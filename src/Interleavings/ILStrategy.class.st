"
I decide, at each place where the virtual machine could switch processes, whether it does. By default it never does: a process goes on until it waits, yields or ends.

The scheduler of a run asks me with `chooseAmong:in:` when something happened that another process could notice. `insistsAt:` lets me ask for a choice at any other place.
"
Class {
	#name : 'ILStrategy',
	#superclass : 'Object',
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'deciding' }
ILStrategy >> chooseAmong: count in: aScheduler [
	"Answer 0 to go on, or which of count switches to make"

	^ 0
]

{ #category : 'deciding' }
ILStrategy >> finish: aScheduler [
	"The run is over"
]

{ #category : 'deciding' }
ILStrategy >> insistsAt: aPoint [
	"Whether I want to be asked at place number aPoint of the run, also if nothing happened there that another process could notice"

	^ false
]

{ #category : 'deciding' }
ILStrategy >> start: aScheduler [
	"A run begins"
]
